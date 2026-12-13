// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#import "flutter/shell/platform/darwin/ios/ios_context_gl_impeller.h"

#include <dlfcn.h>

#include <map>
#include <thread>

#include "flutter/impeller/renderer/backend/gles/context_gles.h"
#include "flutter/impeller/renderer/backend/gles/proc_table_gles.h"
#include "flutter/impeller/renderer/backend/gles/reactor_gles.h"
#include "impeller/entity/gles/entity_shaders_gles.h"
#include "impeller/entity/gles/framebuffer_blend_shaders_gles.h"

FLUTTER_ASSERT_ARC

namespace flutter {

/// Tells Impeller on which threads it may issue GL calls right now.
class IOSContextGLImpeller::ReactorWorker final : public impeller::ReactorGLES::Worker {
 public:
  ReactorWorker() = default;

  ~ReactorWorker() override = default;

  // |impeller::ReactorGLES::Worker|
  bool CanReactorReactOnCurrentThreadNow(const impeller::ReactorGLES& reactor) const override {
    impeller::ReaderLock lock(mutex_);
    auto found = reactions_allowed_.find(std::this_thread::get_id());
    return found != reactions_allowed_.end() && found->second;
  }

  void SetReactionsAllowedOnCurrentThread(bool allowed) {
    impeller::WriterLock lock(mutex_);
    reactions_allowed_[std::this_thread::get_id()] = allowed;
  }

 private:
  mutable impeller::RWMutex mutex_;
  std::map<std::thread::id, bool> reactions_allowed_ IPLR_GUARDED_BY(mutex_);

  FML_DISALLOW_COPY_AND_ASSIGN(ReactorWorker);
};

static std::shared_ptr<impeller::Context> CreateImpellerContext(const Settings& settings) {
  auto proc_table = std::make_unique<impeller::ProcTableGLES>(
      [](const char* name) -> void* { return dlsym(RTLD_DEFAULT, name); });
  if (!proc_table->IsValid()) {
    FML_LOG(ERROR) << "Could not create OpenGL proc table.";
    return nullptr;
  }

  // 32-bit devices have OpenGL ES 2, or use it through an ES 2 context.
  std::vector<std::shared_ptr<fml::Mapping>> shader_mappings = {
      std::make_shared<fml::NonOwnedMapping>(impeller_entity_shaders_gles_data,
                                             impeller_entity_shaders_gles_length),
      std::make_shared<fml::NonOwnedMapping>(impeller_framebuffer_blend_shaders_gles_data,
                                             impeller_framebuffer_blend_shaders_gles_length),
  };
  auto context = impeller::ContextGLES::Create(
      impeller::Flags{
          .antialiased_lines = settings.impeller_antialiased_lines,
          .use_sdfs = settings.impeller_use_sdfs,
      },
      std::move(proc_table), shader_mappings, /*enable_gpu_tracing=*/false);
  if (!context) {
    FML_LOG(ERROR) << "Could not create OpenGLES Impeller Context.";
  }
  return context;
}

IOSContextGLImpeller::IOSContextGLImpeller(const Settings& settings)
    : reactor_worker_(std::make_shared<ReactorWorker>()) {
  onscreen_context_ = [[EAGLContext alloc] initWithAPI:kEAGLRenderingAPIOpenGLES2];
  resource_context_ = [[EAGLContext alloc] initWithAPI:kEAGLRenderingAPIOpenGLES2
                                            sharegroup:onscreen_context_.sharegroup];
  if (!onscreen_context_ || !resource_context_) {
    FML_LOG(ERROR) << "Could not create OpenGL ES 2 contexts.";
    return;
  }

  // Creating the impeller::Context requires a current context.
  EAGLContext* previous = [EAGLContext currentContext];
  if (![EAGLContext setCurrentContext:resource_context_]) {
    FML_LOG(ERROR) << "Could not make the OpenGL ES context current.";
    return;
  }
  auto context = CreateImpellerContext(settings);
  [EAGLContext setCurrentContext:previous];

  if (!context ||
      !impeller::ContextGLES::Cast(*context).AddReactorWorker(reactor_worker_).has_value()) {
    FML_LOG(ERROR) << "Could not set up Impeller with OpenGL ES.";
    return;
  }
  impeller_context_ = std::move(context);
  FML_LOG(IMPORTANT) << "Using the Impeller rendering backend (OpenGLES).";
}

IOSContextGLImpeller::~IOSContextGLImpeller() = default;

bool IOSContextGLImpeller::MakeCurrent(EAGLContext* context) {
  if (!impeller_context_ || ![EAGLContext setCurrentContext:context]) {
    return false;
  }
  reactor_worker_->SetReactionsAllowedOnCurrentThread(true);
  return true;
}

bool IOSContextGLImpeller::ClearCurrent() {
  reactor_worker_->SetReactionsAllowedOnCurrentThread(false);
  return [EAGLContext setCurrentContext:nil];
}

bool IOSContextGLImpeller::OnscreenContextMakeCurrent() {
  return MakeCurrent(onscreen_context_);
}

bool IOSContextGLImpeller::OnscreenContextClearCurrent() {
  return ClearCurrent();
}

bool IOSContextGLImpeller::ResourceContextMakeCurrent() {
  return MakeCurrent(resource_context_);
}

void IOSContextGLImpeller::ResourceContextClearCurrent() {
  ClearCurrent();
}

IOSRenderingBackend IOSContextGLImpeller::GetBackend() const {
  return IOSRenderingBackend::kImpeller;
}

std::shared_ptr<impeller::Context> IOSContextGLImpeller::GetImpellerContext() const {
  return impeller_context_;
}

std::unique_ptr<Texture> IOSContextGLImpeller::CreateExternalTexture(
    int64_t texture_id,
    NSObject<FlutterTexture>* texture) {
  FML_LOG(ERROR) << "External textures are not supported with OpenGL ES on iOS.";
  return nullptr;
}

}  // namespace flutter
