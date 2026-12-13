// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#include "flutter/shell/platform/darwin/ios/ios_context.h"

#include <memory>

#include "flutter/fml/logging.h"
#import "flutter/shell/platform/darwin/common/InternalFlutterSwiftCommon/InternalFlutterSwiftCommon.h"
#if SHELL_ENABLE_GL
#include "flutter/shell/platform/darwin/ios/ios_context_gl_impeller.h"
#endif
#if SHELL_ENABLE_METAL
#include "flutter/shell/platform/darwin/ios/ios_context_metal_impeller.h"
#endif

FLUTTER_ASSERT_ARC

namespace flutter {

IOSContext::IOSContext() = default;

IOSContext::~IOSContext() = default;

std::unique_ptr<IOSContext> IOSContext::Create(
    const std::shared_ptr<const fml::SyncSwitch>& is_gpu_disabled_sync_switch,
    const Settings& settings) {
#if SHELL_ENABLE_METAL
  return std::make_unique<IOSContextMetalImpeller>(settings, is_gpu_disabled_sync_switch);
#else
  return std::make_unique<IOSContextGLImpeller>(settings);
#endif
}

bool IOSContext::ResourceContextMakeCurrent() {
  return true;
}

void IOSContext::ResourceContextClearCurrent() {}

std::shared_ptr<impeller::Context> IOSContext::GetImpellerContext() const {
  return nullptr;
}

std::shared_ptr<impeller::AiksContext> IOSContext::GetAiksContext() const {
  return nullptr;
}

}  // namespace flutter
