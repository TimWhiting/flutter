// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#import "flutter/shell/platform/darwin/ios/ios_surface_gl_impeller.h"

#import <OpenGLES/EAGLDrawable.h>
#import <OpenGLES/ES2/gl.h>
#import <OpenGLES/ES2/glext.h>

#include "flutter/shell/gpu/gpu_surface_gl_impeller.h"

FLUTTER_ASSERT_ARC

namespace flutter {

IOSSurfaceGLImpeller::IOSSurfaceGLImpeller(CAEAGLLayer* layer,
                                           const std::shared_ptr<IOSContextGLImpeller>& context)
    : IOSSurface(context), layer_(layer), gl_context_(context) {
  layer_.drawableProperties = @{
    kEAGLDrawablePropertyColorFormat : kEAGLColorFormatRGBA8,
    kEAGLDrawablePropertyRetainedBacking : @NO,
  };
}

IOSSurfaceGLImpeller::~IOSSurfaceGLImpeller() {
  // Runs on the platform thread, after the raster thread has let go.
  EAGLContext* previous = [EAGLContext currentContext];
  if (buffers_.layer_fbo != 0 && gl_context_->OnscreenContextMakeCurrent()) {
    const GLuint fbos[] = {buffers_.layer_fbo, buffers_.msaa_fbo};
    const GLuint renderbuffers[] = {buffers_.layer_color, buffers_.msaa_color,
                                    buffers_.msaa_depth_stencil};
    glDeleteFramebuffers(2, fbos);
    glDeleteRenderbuffers(3, renderbuffers);
    gl_context_->OnscreenContextClearCurrent();
  }
  [EAGLContext setCurrentContext:previous];
}

bool IOSSurfaceGLImpeller::IsValid() const {
  return layer_ != nil && gl_context_->GetImpellerContext() != nullptr;
}

void IOSSurfaceGLImpeller::UpdateStorageSizeIfNecessary() {
  // Done on the raster thread, in GLContextFBO.
}

std::unique_ptr<Surface> IOSSurfaceGLImpeller::CreateGPUSurface() {
  // Constructing the surface compiles shaders.
  if (!IsValid() || !gl_context_->OnscreenContextMakeCurrent()) {
    return nullptr;
  }
  auto surface = std::make_unique<GPUSurfaceGLImpeller>(this, gl_context_->GetImpellerContext(),
                                                        /*render_to_surface=*/true);
  return surface->IsValid() ? std::move(surface) : nullptr;
}

std::unique_ptr<GLContextResult> IOSSurfaceGLImpeller::GLContextMakeCurrent() {
  return std::make_unique<GLContextDefaultResult>(gl_context_->OnscreenContextMakeCurrent());
}

bool IOSSurfaceGLImpeller::GLContextClearCurrent() {
  return gl_context_->OnscreenContextClearCurrent();
}

bool IOSSurfaceGLImpeller::ResizeFramebuffers(int32_t width, int32_t height) const {
  Framebuffers& b = buffers_;
  if (b.layer_fbo == 0) {
    glGenFramebuffers(1, &b.layer_fbo);
    glGenFramebuffers(1, &b.msaa_fbo);
    glGenRenderbuffers(1, &b.layer_color);
    glGenRenderbuffers(1, &b.msaa_color);
    glGenRenderbuffers(1, &b.msaa_depth_stencil);
  }

  glBindFramebuffer(GL_FRAMEBUFFER, b.layer_fbo);
  glBindRenderbuffer(GL_RENDERBUFFER, b.layer_color);
  if (![[EAGLContext currentContext] renderbufferStorage:GL_RENDERBUFFER fromDrawable:layer_]) {
    FML_LOG(ERROR) << "Could not allocate storage for the layer.";
    return false;
  }
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, b.layer_color);

  // The layer decides its own size. While rotating it can differ from the frame
  // for a moment, and then the next frame tries again.
  GLint layer_width = 0;
  GLint layer_height = 0;
  glGetRenderbufferParameteriv(GL_RENDERBUFFER, GL_RENDERBUFFER_WIDTH, &layer_width);
  glGetRenderbufferParameteriv(GL_RENDERBUFFER, GL_RENDERBUFFER_HEIGHT, &layer_height);

  glBindFramebuffer(GL_FRAMEBUFFER, b.msaa_fbo);
  glBindRenderbuffer(GL_RENDERBUFFER, b.msaa_color);
  glRenderbufferStorageMultisampleAPPLE(GL_RENDERBUFFER, 4, GL_RGBA8_OES, layer_width,
                                        layer_height);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, b.msaa_color);
  glBindRenderbuffer(GL_RENDERBUFFER, b.msaa_depth_stencil);
  glRenderbufferStorageMultisampleAPPLE(GL_RENDERBUFFER, 4, GL_DEPTH24_STENCIL8_OES, layer_width,
                                        layer_height);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_DEPTH_ATTACHMENT, GL_RENDERBUFFER,
                            b.msaa_depth_stencil);
  glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_STENCIL_ATTACHMENT, GL_RENDERBUFFER,
                            b.msaa_depth_stencil);
  const GLenum status = glCheckFramebufferStatus(GL_FRAMEBUFFER);
  const GLenum error = glGetError();
  if (status != GL_FRAMEBUFFER_COMPLETE || error != GL_NO_ERROR) {
    FML_LOG(ERROR) << "Could not create the onscreen framebuffer: status " << status << ", error "
                   << error;
    return false;
  }
  b.width = layer_width;
  b.height = layer_height;
  return true;
}

GLFBOInfo IOSSurfaceGLImpeller::GLContextFBO(GLFrameInfo frame_info) const {
  const auto width = static_cast<int32_t>(frame_info.width);
  const auto height = static_cast<int32_t>(frame_info.height);
  if (width != buffers_.width || height != buffers_.height) {
    ResizeFramebuffers(width, height);
  }
  return GLFBOInfo{.fbo_id = buffers_.msaa_fbo};
}

bool IOSSurfaceGLImpeller::GLContextPresent(const GLPresentInfo& present_info) {
  glBindFramebuffer(GL_READ_FRAMEBUFFER_APPLE, buffers_.msaa_fbo);
  glBindFramebuffer(GL_DRAW_FRAMEBUFFER_APPLE, buffers_.layer_fbo);
  glDisable(GL_SCISSOR_TEST);
  glResolveMultisampleFramebufferAPPLE();

  // The multisampled contents are never needed again.
  const GLenum discards[] = {GL_COLOR_ATTACHMENT0, GL_DEPTH_ATTACHMENT, GL_STENCIL_ATTACHMENT};
  glDiscardFramebufferEXT(GL_READ_FRAMEBUFFER_APPLE, 3, discards);

  glBindRenderbuffer(GL_RENDERBUFFER, buffers_.layer_color);
  return [[EAGLContext currentContext] presentRenderbuffer:GL_RENDERBUFFER];
}

SurfaceFrame::FramebufferInfo IOSSurfaceGLImpeller::GLContextFramebufferInfo() const {
  auto info = SurfaceFrame::FramebufferInfo{};
  info.supports_readback = true;
  info.supports_partial_repaint = false;
  return info;
}

sk_sp<const GrGLInterface> IOSSurfaceGLImpeller::GetGLInterface() const {
  return nullptr;
}

bool IOSSurfaceGLImpeller::AllowsDrawingWhenGpuDisabled() const {
  // iOS stops apps that use OpenGL in the background.
  return false;
}

}  // namespace flutter
