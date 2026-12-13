// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#ifndef FLUTTER_SHELL_PLATFORM_DARWIN_IOS_IOS_CONTEXT_GL_IMPELLER_H_
#define FLUTTER_SHELL_PLATFORM_DARWIN_IOS_IOS_CONTEXT_GL_IMPELLER_H_

#import <OpenGLES/EAGL.h>

#import "flutter/shell/platform/darwin/ios/ios_context.h"

namespace flutter {

/// Impeller on OpenGL ES, for 32-bit devices without Metal.
///
/// Holds two GL contexts that share resources: one for the raster thread and one
/// for uploading textures from the IO thread.
class IOSContextGLImpeller final : public IOSContext {
 public:
  explicit IOSContextGLImpeller(const Settings& settings);

  ~IOSContextGLImpeller() override;

  bool OnscreenContextMakeCurrent();
  bool OnscreenContextClearCurrent();

  // |IOSContext|
  bool ResourceContextMakeCurrent() override;

  // |IOSContext|
  void ResourceContextClearCurrent() override;

  // |IOSContext|
  IOSRenderingBackend GetBackend() const override;

  // |IOSContext|
  std::shared_ptr<impeller::Context> GetImpellerContext() const override;

  // |IOSContext|
  std::unique_ptr<Texture> CreateExternalTexture(int64_t texture_id,
                                                 NSObject<FlutterTexture>* texture) override;

 private:
  class ReactorWorker;

  bool MakeCurrent(EAGLContext* context);
  bool ClearCurrent();

  EAGLContext* onscreen_context_;
  EAGLContext* resource_context_;
  std::shared_ptr<ReactorWorker> reactor_worker_;
  std::shared_ptr<impeller::Context> impeller_context_;

  FML_DISALLOW_COPY_AND_ASSIGN(IOSContextGLImpeller);
};

}  // namespace flutter

#endif  // FLUTTER_SHELL_PLATFORM_DARWIN_IOS_IOS_CONTEXT_GL_IMPELLER_H_
