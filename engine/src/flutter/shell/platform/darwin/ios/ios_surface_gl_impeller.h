// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#ifndef FLUTTER_SHELL_PLATFORM_DARWIN_IOS_IOS_SURFACE_GL_IMPELLER_H_
#define FLUTTER_SHELL_PLATFORM_DARWIN_IOS_IOS_SURFACE_GL_IMPELLER_H_

#import <QuartzCore/CAEAGLLayer.h>

#include "flutter/shell/gpu/gpu_surface_gl_delegate.h"
#import "flutter/shell/platform/darwin/ios/ios_context_gl_impeller.h"
#import "flutter/shell/platform/darwin/ios/ios_surface.h"

namespace flutter {

/// Draws into a CAEAGLLayer.
///
/// iOS has no default framebuffer. Impeller draws into a multisampled
/// framebuffer with depth and stencil, which is resolved into the layer's own
/// renderbuffer when the frame is presented.
class IOSSurfaceGLImpeller final : public IOSSurface, public GPUSurfaceGLDelegate {
 public:
  IOSSurfaceGLImpeller(CAEAGLLayer* layer, const std::shared_ptr<IOSContextGLImpeller>& context);

  ~IOSSurfaceGLImpeller() override;

  // |IOSSurface|
  bool IsValid() const override;

  // |IOSSurface|
  void UpdateStorageSizeIfNecessary() override;

  // |IOSSurface|
  std::unique_ptr<Surface> CreateGPUSurface() override;

  // |GPUSurfaceGLDelegate|
  std::unique_ptr<GLContextResult> GLContextMakeCurrent() override;

  // |GPUSurfaceGLDelegate|
  bool GLContextClearCurrent() override;

  // |GPUSurfaceGLDelegate|
  bool GLContextPresent(const GLPresentInfo& present_info) override;

  // |GPUSurfaceGLDelegate|
  GLFBOInfo GLContextFBO(GLFrameInfo frame_info) const override;

  // |GPUSurfaceGLDelegate|
  SurfaceFrame::FramebufferInfo GLContextFramebufferInfo() const override;

  // |GPUSurfaceGLDelegate|
  sk_sp<const GrGLInterface> GetGLInterface() const override;

  // |GPUSurfaceGLDelegate|
  bool AllowsDrawingWhenGpuDisabled() const override;

 private:
  // GL names. Only used on the raster thread.
  struct Framebuffers {
    uint32_t layer_fbo = 0;
    uint32_t layer_color = 0;
    uint32_t msaa_fbo = 0;
    uint32_t msaa_color = 0;
    uint32_t msaa_depth_stencil = 0;
    int32_t width = 0;
    int32_t height = 0;
  };

  bool ResizeFramebuffers(int32_t width, int32_t height) const;

  CAEAGLLayer* layer_;
  std::shared_ptr<IOSContextGLImpeller> gl_context_;
  // Allocated when a frame asks for its framebuffer, which is a const method.
  mutable Framebuffers buffers_;

  FML_DISALLOW_COPY_AND_ASSIGN(IOSSurfaceGLImpeller);
};

}  // namespace flutter

#endif  // FLUTTER_SHELL_PLATFORM_DARWIN_IOS_IOS_SURFACE_GL_IMPELLER_H_
