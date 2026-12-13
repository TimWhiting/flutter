// Functions that Dart, libc++ and friends expect but iOS 9 does not have.
// Built only for 32-bit iOS. Linking against the iOS 9.3 SDK proves that
// nothing else is missing.

#include <errno.h>
#include <fcntl.h>
#include <mach/mach.h>
#include <mach/mach_time.h>
#include <stdint.h>
#include <sys/stat.h>
#include <sys/time.h>
#include <time.h>

#define EXPORT __attribute__((visibility("hidden")))

static uint64_t MonotonicNanos(void) {
  static mach_timebase_info_data_t info;  // Idempotent, so a race is harmless.
  if (info.denom == 0) mach_timebase_info(&info);
  // Split to avoid overflowing 64 bits: the A5 timebase is 125/3.
  const uint64_t ticks = mach_absolute_time();
  return (ticks / info.denom) * info.numer +
         (ticks % info.denom) * info.numer / info.denom;
}

static uint64_t ThreadCpuNanos(void) {
  thread_basic_info_data_t info;
  mach_msg_type_number_t count = THREAD_BASIC_INFO_COUNT;
  mach_port_t thread = mach_thread_self();
  kern_return_t r = thread_info(thread, THREAD_BASIC_INFO,
                                (thread_info_t)&info, &count);
  mach_port_deallocate(mach_task_self(), thread);
  if (r != KERN_SUCCESS) return 0;
  return (uint64_t)(info.user_time.seconds + info.system_time.seconds) *
             1000000000ull +
         (uint64_t)(info.user_time.microseconds +
                    info.system_time.microseconds) *
             1000ull;
}

EXPORT uint64_t clock_gettime_nsec_np(clockid_t clock) {
  switch (clock) {
    case CLOCK_REALTIME: {
      struct timeval tv;
      gettimeofday(&tv, 0);
      return (uint64_t)tv.tv_sec * 1000000000ull + (uint64_t)tv.tv_usec * 1000;
    }
    case CLOCK_MONOTONIC:
    case CLOCK_MONOTONIC_RAW:
    case CLOCK_MONOTONIC_RAW_APPROX:
    case CLOCK_UPTIME_RAW:
    case CLOCK_UPTIME_RAW_APPROX:
      return MonotonicNanos();  // Stops while the device sleeps.
    case CLOCK_THREAD_CPUTIME_ID:
      return ThreadCpuNanos();
    default:
      errno = EINVAL;
      return 0;
  }
}

EXPORT int clock_gettime(clockid_t clock, struct timespec* ts) {
  errno = 0;
  const uint64_t ns = clock_gettime_nsec_np(clock);
  if (ns == 0 && errno == EINVAL) return -1;
  ts->tv_sec = (time_t)(ns / 1000000000ull);
  ts->tv_nsec = (long)(ns % 1000000000ull);
  return 0;
}

// @available checks. The version in Apple's libclang_rt is prebuilt Thumb code
// that passes a function pointer to dispatch_once_f, which the Xcode 27 linker
// breaks.

#include <CoreFoundation/CoreFoundation.h>
#include <stdio.h>
#include <stdlib.h>

static int32_t EncodedOSVersion(void) {
  static int32_t cached;  // Idempotent, so a race is harmless.
  if (cached != 0) return cached;
  int32_t result = 9 << 16;
  FILE* file = fopen("/System/Library/CoreServices/SystemVersion.plist", "r");
  if (file != NULL) {
    UInt8 buffer[8192];
    const size_t size = fread(buffer, 1, sizeof(buffer), file);
    fclose(file);
    CFDataRef data = CFDataCreate(NULL, buffer, (CFIndex)size);
    CFPropertyListRef plist = CFPropertyListCreateWithData(
        NULL, data, kCFPropertyListImmutable, NULL, NULL);
    CFRelease(data);
    if (plist != NULL) {
      char text[32];
      CFStringRef version =
          CFGetTypeID(plist) == CFDictionaryGetTypeID()
              ? CFDictionaryGetValue(plist, CFSTR("ProductVersion"))
              : NULL;
      int major = 0, minor = 0, patch = 0;
      if (version != NULL &&
          CFStringGetCString(version, text, sizeof(text), kCFStringEncodingUTF8) &&
          sscanf(text, "%d.%d.%d", &major, &minor, &patch) >= 1) {
        result = (major << 16) | (minor << 8) | patch;
      }
      CFRelease(plist);
    }
  }
  cached = result;
  return result;
}

EXPORT int32_t __isOSVersionAtLeast(int32_t major, int32_t minor, int32_t patch) {
  return EncodedOSVersion() >= ((major << 16) | (minor << 8) | patch);
}

EXPORT int32_t __isPlatformVersionAtLeast(uint32_t platform, uint32_t major,
                                          uint32_t minor, uint32_t patch) {
  return __isOSVersionAtLeast((int32_t)major, (int32_t)minor, (int32_t)patch);
}

// For libc++, which sets times on paths only.
EXPORT int utimensat(int dir, const char* path, const struct timespec times[2],
                     int flags) {
  if (dir != AT_FDCWD || flags != 0) {
    errno = ENOSYS;
    return -1;
  }
  if (!times) return utimes(path, 0);
  struct stat st;
  struct timeval now, tv[2];
  if (stat(path, &st) != 0) return -1;
  gettimeofday(&now, 0);
  const struct timespec old[2] = {st.st_atimespec, st.st_mtimespec};
  for (int i = 0; i < 2; i++) {
    const struct timespec t = times[i].tv_nsec == UTIME_OMIT ? old[i] : times[i];
    tv[i].tv_sec = t.tv_sec;
    tv[i].tv_usec = t.tv_nsec / 1000;
    if (times[i].tv_nsec == UTIME_NOW) tv[i] = now;
  }
  return utimes(path, tv);
}

// Only called on iOS 13 and later. Zero means unknown.
EXPORT size_t os_proc_available_memory(void) { return 0; }
