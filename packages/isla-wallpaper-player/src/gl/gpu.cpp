// Play mode's GPU: the EGL device of Isla's render node, a surfaceless GL context, the dmabuf pool and the fences.
#include "gpu.h"

#include "../core/log.h"
#include "functions.h"

#include <cstdio>
#include <cstring>
#include <initializer_list>
#include <poll.h>
#include <unistd.h>

namespace player {

using namespace wallproto;

namespace {

bool hasExtension(const char *list, const char *name)
{
    const size_t n = std::strlen(name);
    for (const char *p = list; p && (p = std::strstr(p, name)); p += n)
        if ((p == list || p[-1] == ' ') && (p[n] == ' ' || p[n] == 0))
            return true;
    return false;
}

// The device whose DRM render node is `node`, initialized, or none.
EGLDisplay displayOf(const char *node)
{
    const Egl &egl = Egl::get();
    EGLDeviceEXT devices[16];
    EGLint count = 0;
    if (!egl.queryDevices || !egl.queryDevices(16, devices, &count))
        return EGL_NO_DISPLAY;
    for (EGLint i = 0; i < count; i++) {
        const char *path = egl.queryDeviceString(devices[i], EGL_DRM_RENDER_NODE_FILE_EXT);
        if (!path || std::strcmp(path, node) != 0)
            continue;
        EGLDisplay d = egl.platformDisplay(EGL_PLATFORM_DEVICE_EXT, devices[i], nullptr);
        if (d != EGL_NO_DISPLAY && eglInitialize(d, nullptr, nullptr))
            return d;
    }
    return EGL_NO_DISPLAY;
}

// OpenGL 4.5 core, else 3.3 core (mpv's GL renderer needs 3.x or more).
EGLContext createContext(EGLDisplay display)
{
    eglBindAPI(EGL_OPENGL_API);
    for (EGLint minor : {5, 3}) {
        const EGLint major = minor == 5 ? 4 : 3;
        const EGLint attributes[] = {EGL_CONTEXT_MAJOR_VERSION,
                                     major,
                                     EGL_CONTEXT_MINOR_VERSION,
                                     minor,
                                     EGL_CONTEXT_OPENGL_PROFILE_MASK,
                                     EGL_CONTEXT_OPENGL_CORE_PROFILE_BIT,
                                     EGL_NONE};
        EGLContext c = eglCreateContext(display, EGL_NO_CONFIG_KHR, EGL_NO_CONTEXT, attributes);
        if (c != EGL_NO_CONTEXT)
            return c;
    }
    return EGL_NO_CONTEXT;
}

} // namespace

bool Gpu::open(uint32_t minor)
{
    char node[32];
    std::snprintf(node, sizeof node, "/dev/dri/renderD%u", minor);
    m_display = displayOf(node);
    if (m_display == EGL_NO_DISPLAY) {
        logLine("no EGL device for %s", node);
        return false;
    }
    const char *extensions = eglQueryString(m_display, EGL_EXTENSIONS);
    for (const char *needed : {"EGL_MESA_image_dma_buf_export", "EGL_ANDROID_native_fence_sync",
                               "EGL_KHR_surfaceless_context", "EGL_KHR_no_config_context"}) {
        if (!hasExtension(extensions, needed)) {
            logLine("%s lacks %s", node, needed);
            return false;
        }
    }
    m_context = createContext(m_display);
    if (m_context == EGL_NO_CONTEXT || !eglMakeCurrent(m_display, EGL_NO_SURFACE, EGL_NO_SURFACE, m_context)
        || !Gl::load()) {
        logLine("no OpenGL context on %s (0x%x)", node, eglGetError());
        return false;
    }
    const char *vendor = eglQueryString(m_display, EGL_VENDOR);
    m_nvidia = vendor && std::strstr(vendor, "NVIDIA") != nullptr;
    logLine("rendering on %s: %s", node, vendor ? vendor : "?");
    return true;
}

bool Gpu::createPool(uint32_t width, uint32_t height)
{
    const Gl &gl = Gl::get();
    m_width = width;
    m_height = height;
    gl.genTextures(GLsizei(kPool), m_textures);
    gl.genFramebuffers(GLsizei(kPool), m_fbos);
    for (uint32_t i = 0; i < kPool; i++) {
        gl.bindTexture(GL_TEXTURE_2D, m_textures[i]);
        gl.texStorage2D(GL_TEXTURE_2D, 1, GL_RGBA8, GLsizei(width), GLsizei(height));
        gl.bindFramebuffer(GL_FRAMEBUFFER, m_fbos[i]);
        gl.framebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, m_textures[i], 0);
        if (gl.checkFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE)
            return false;
    }
    gl.bindFramebuffer(GL_FRAMEBUFFER, 0);
    return exportPool();
}

// Each texture as an EGLImage, exported; one plane, and the same fourcc,
// modifier, stride and offset for all three (one Buffers packet).
bool Gpu::exportPool()
{
    const Egl &egl = Egl::get();
    for (uint32_t i = 0; i < kPool; i++) {
        EGLImageKHR image = egl.createImage(m_display, m_context, EGL_GL_TEXTURE_2D_KHR,
                                            reinterpret_cast<EGLClientBuffer>(uintptr_t(m_textures[i])), nullptr);
        int fourcc = 0, planes = 0;
        EGLuint64KHR modifier = 0;
        EGLint stride = 0, offset = 0;
        const bool ok = image != EGL_NO_IMAGE_KHR && egl.exportQuery(m_display, image, &fourcc, &planes, &modifier)
                        && planes == 1 && egl.exportImage(m_display, image, &m_dmabufs[i], &stride, &offset);
        if (image != EGL_NO_IMAGE_KHR)
            egl.destroyImage(m_display, image);
        if (!ok
            || (i > 0 && (fourcc != m_fourcc || modifier != m_modifier || stride != m_stride || offset != m_offset))) {
            logLine("dmabuf export failed (buffer %u, %d planes, 0x%x)", i, planes, eglGetError());
            return false;
        }
        m_fourcc = fourcc;
        m_modifier = modifier;
        m_stride = stride;
        m_offset = offset;
    }
    logLine("pool: %ux%u fourcc %.4s modifier 0x%016llx stride %d", m_width, m_height,
            reinterpret_cast<const char *>(&m_fourcc), static_cast<unsigned long long>(m_modifier), m_stride);
    return true;
}

Packet Gpu::buffers() const
{
    Packet b = make(Buffers);
    b.mode = TransportDmabuf;
    b.width = m_width;
    b.height = m_height;
    b.index = kPool;
    b.fourcc = uint32_t(m_fourcc);
    b.stride = uint32_t(m_stride);
    b.offset = uint32_t(m_offset);
    b.modifier = m_modifier;
    return b;
}

void Gpu::waitFence(int fd)
{
    const Egl &egl = Egl::get();
    const EGLint attributes[] = {EGL_SYNC_NATIVE_FENCE_FD_ANDROID, fd, EGL_NONE};
    EGLSyncKHR sync = egl.createSync(m_display, EGL_SYNC_NATIVE_FENCE_ANDROID, attributes);
    if (sync == EGL_NO_SYNC_KHR) {
        // Not imported: wait for it on the processor (a sync_file polls
        // readable once signalled), never skip the wait.
        logLine("release fence not imported, waiting on it");
        pollfd p = {fd, POLLIN, 0};
        poll(&p, 1, 1000);
        close(fd);
        return;
    }
    egl.waitSync(m_display, sync, 0);
    egl.destroySync(m_display, sync);
}

int Gpu::renderFence()
{
    const Egl &egl = Egl::get();
    EGLSyncKHR sync = egl.createSync(m_display, EGL_SYNC_NATIVE_FENCE_ANDROID, nullptr);
    Gl::get().flush();
    if (sync == EGL_NO_SYNC_KHR)
        return -1;
    const int fd = egl.dupNativeFence(m_display, sync);
    egl.destroySync(m_display, sync);
    return fd;
}

void Gpu::readPixels(uint32_t index, uint8_t *dst)
{
    const Gl &gl = Gl::get();
    gl.bindFramebuffer(GL_READ_FRAMEBUFFER, m_fbos[index]);
    gl.pixelStorei(GL_PACK_ALIGNMENT, 4);
    gl.readPixels(0, 0, GLsizei(m_width), GLsizei(m_height), GL_RGBA, GL_UNSIGNED_BYTE, dst);
    gl.bindFramebuffer(GL_READ_FRAMEBUFFER, 0);
}

void *Gpu::procAddress(void *, const char *name)
{
    return reinterpret_cast<void *>(eglGetProcAddress(name));
}

} // namespace player
