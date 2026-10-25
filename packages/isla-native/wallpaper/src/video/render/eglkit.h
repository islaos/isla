// EglKit: the EGL calls the video import needs on Qt's render thread: the render node under Qt's display, dmabuf images, and the release fence.
#pragma once

#include <cstdint>

// All of these run on the render thread with Qt's OpenGL context current
// (Isla's RHI is OpenGL on EGL, Wayland platform).
namespace EglKit {

// The minor of the render node Qt draws with (/dev/dri/renderD<minor>):
// EGL_EXT_device_query on the current display, else the node whose driver
// matches the EGL vendor (NVIDIA to nvidia). 0 when unknown.
int renderMinor();
// Whether the current display imports dmabufs with modifiers and has
// native fences (EGL_ANDROID_native_fence_sync, EGL_KHR_wait_sync).
bool canImport();
// An EGLImage over one dmabuf, bound to a new GL texture; 0 on failure
// (the fd is never taken: close it after).
unsigned importDmabuf(int fd, uint32_t width, uint32_t height, uint32_t fourcc, uint32_t stride, uint32_t offset,
                      uint64_t modifier, void **image);
void destroyImage(void *image);
// A sync_file that signals once the GL work queued so far is done; -1
// without native fences (the reader then releases without one).
int fenceAfterQueued();

} // namespace EglKit
