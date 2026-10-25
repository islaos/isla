// Play mode's GPU: a surfaceless GL context on the EGL device of Isla's render node, the pool of exported dmabufs and the fences both ways.
#pragma once

#include "wallproto.h"

#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <cstdint>

namespace player {

class Gpu
{
public:
    // The EGL device whose render node is /dev/dri/renderD<minor>, a
    // surfaceless OpenGL core context on it, made current.
    bool open(uint32_t minor);
    // kPool GL_RGBA8 textures of width x height, each with a framebuffer,
    // exported as dmabufs (one plane, the same layout for all).
    bool createPool(uint32_t width, uint32_t height);

    // Buffers{Dmabuf} for the pool, and its fds (the pool keeps them).
    wallproto::Packet buffers() const;
    const int *dmabufs() const { return m_dmabufs; }
    int framebuffer(uint32_t index) const { return int(m_fbos[index]); }

    // Makes this context's queue wait on Isla's release fence (a GPU wait,
    // the thread goes on). Takes `fd`.
    void waitFence(int fd);
    // A sync_file that signals when the work queued so far is done (the
    // queue is flushed), or -1.
    int renderFence();
    // Buffer `index`'s pixels into `dst`, rows top first (synchronous).
    void readPixels(uint32_t index, uint8_t *dst);

    // mpv's get_proc_address.
    static void *procAddress(void *, const char *name);
    // Whether the device runs NVIDIA's GL (the only one NVDEC's CUDA
    // interop works with).
    bool nvidia() const { return m_nvidia; }

private:
    bool exportPool();

    EGLDisplay m_display = EGL_NO_DISPLAY;
    EGLContext m_context = EGL_NO_CONTEXT;
    uint32_t m_width = 0;
    uint32_t m_height = 0;
    bool m_nvidia = false;
    unsigned m_textures[wallproto::kPool] = {};
    unsigned m_fbos[wallproto::kPool] = {};
    int m_dmabufs[wallproto::kPool] = {-1, -1, -1};
    int m_fourcc = 0;
    int m_stride = 0;
    int m_offset = 0;
    uint64_t m_modifier = 0;
};

} // namespace player
