// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#import "flutter/shell/platform/darwin/ios/rendering_api_selection.h"

#include <Foundation/Foundation.h>
#include <Metal/Metal.h>
#include <QuartzCore/CAEAGLLayer.h>
#import <QuartzCore/CAMetalLayer.h>
#import <TargetConditionals.h>

#include "flutter/fml/logging.h"
#import "flutter/shell/platform/darwin/common/InternalFlutterSwiftCommon/InternalFlutterSwiftCommon.h"
#import "flutter/shell/platform/darwin/common/framework/Headers/FlutterMacros.h"
#if SHELL_ENABLE_METAL
#include "flutter/shell/platform/darwin/ios/framework/Source/FlutterMetalLayer.h"
#endif

FLUTTER_ASSERT_ARC

namespace flutter {
namespace {

#if SHELL_ENABLE_METAL
bool IsMetalAvailable() {
  bool ios_version_supports_metal = false;
  if (@available(iOS METAL_IOS_VERSION_BASELINE, *)) {
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    ios_version_supports_metal = [device supportsFeatureSet:MTLFeatureSet_iOS_GPUFamily1_v3];
  }
  return ios_version_supports_metal;
}
#endif

}  // namespace

Class GetCoreAnimationLayerClass() {
#if !SHELL_ENABLE_METAL
  return [CAEAGLLayer class];
#else
  static bool metal_available = IsMetalAvailable();
  FML_CHECK(metal_available)
      << "Metal is unavailable. On a simulator this means the host environment "
         "does not expose a Metal device; enabling GPU passthrough may fix this.";

  if (@available(iOS METAL_IOS_VERSION_BASELINE, *)) {
    // FlutterMetalLayer reports itself as a CAMetalLayer via -isKindOfClass:.
    if ([FlutterMetalLayer enabled]) {
      return [FlutterMetalLayer class];
    }
    return [CAMetalLayer class];
  }
  FML_CHECK(false) << "Metal availability should already have been checked";
  return [CALayer class];
#endif  // !SHELL_ENABLE_METAL
}

}  // namespace flutter
