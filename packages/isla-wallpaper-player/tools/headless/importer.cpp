// The headless client's GPU side: an EGL device context on the player's render node, the dmabufs as framebuffers, fences both ways.
#include "importer.h"

#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GL/gl.h>
#include <GL/glext.h>
#include <cstdio>
#include <cstring>
#include <unistd.h>

namespace headless {

namespace {

template <typename T>
T fn(const char *name)
{
    return reinterpret_cast<T>(eglGetProcAddress(name));
}

EGLDisplay displayOf(uint32_t minor)
{
    char node[32];
    std::snprintf(node, sizeof node, "/dev/dri/renderD%u", minor);
    auto query = fn<PFNEGLQUERYDEVICESEXTPROC>("eglQueryDevicesEXT");
    auto string = fn<PFNEGLQUERYDEVICESTRINGEXTPROC>("eglQueryDeviceStringEXT");
    auto platform = fn<PFNEGLGETPLATFORMDISPLAYEXTPROC>("eglGetPlatformDisplayEXT");
    EGLDeviceEXT devices[16];
    EGLint n = 0;
    if (!query || !query(16, devices, &n))
        return EGL_NO_DISPLAY;
    for (EGLint i = 0; i < n; i++) {
        const char *path = string(devices[i], EGL_DRM_RENDER_NODE_FILE_EXT);
        if (!path || std::strcmp(path, node) != 0)
            continue;
        EGLDisplay d = platform(EGL_PLATFORM_DEVICE_EXT, devices[i], nullptr);
        if (d != EGL_NO_DISPLAY && eglInitialize(d, nullptr, nullptr))
            return d;
    }
    return EGL_NO_DISPLAY;
}

} // namespace

bool Importer::open(uint32_t minor)
{
    EGLDisplay d = displayOf(minor);
    if (d == EGL_NO_DISPLAY)
        return false;
    eglBindAPI(EGL_OPENGL_API);
    const EGLint attributes[]
        = {EGL_CONTEXT_MAJOR_VERSION,           3,       EGL_CONTEXT_MINOR_VERSION, 3, EGL_CONTEXT_OPENGL_PROFILE_MASK,
           EGL_CONTEXT_OPENGL_CORE_PROFILE_BIT, EGL_NONE};
    EGLContext c = eglCreateContext(d, EGL_NO_CONFIG_KHR, EGL_NO_CONTEXT, attributes);
    m_display = d;
    return c != EGL_NO_CONTEXT && eglMakeCurrent(d, EGL_NO_SURFACE, EGL_NO_SURFACE, c);
}

bool Importer::import(const wallproto::Packet &b, const int *fds)
{
    auto createImage = fn<PFNEGLCREATEIMAGEKHRPROC>("eglCreateImageKHR");
    auto target = fn<PFNGLEGLIMAGETARGETTEXTURE2DOESPROC>("glEGLImageTargetTexture2DOES");
    auto genFramebuffers = fn<PFNGLGENFRAMEBUFFERSPROC>("glGenFramebuffers");
    auto bindFramebuffer = fn<PFNGLBINDFRAMEBUFFERPROC>("glBindFramebuffer");
    auto attach = fn<PFNGLFRAMEBUFFERTEXTURE2DPROC>("glFramebufferTexture2D");
    auto status = fn<PFNGLCHECKFRAMEBUFFERSTATUSPROC>("glCheckFramebufferStatus");
    bool ok = true;
    m_width = b.width;
    for (uint32_t i = 0; i < wallproto::kPool; i++) {
        const EGLint a[] = {EGL_WIDTH,
                            EGLint(b.width),
                            EGL_HEIGHT,
                            EGLint(b.height),
                            EGL_LINUX_DRM_FOURCC_EXT,
                            EGLint(b.fourcc),
                            EGL_DMA_BUF_PLANE0_FD_EXT,
                            fds[i],
                            EGL_DMA_BUF_PLANE0_OFFSET_EXT,
                            EGLint(b.offset),
                            EGL_DMA_BUF_PLANE0_PITCH_EXT,
                            EGLint(b.stride),
                            EGL_DMA_BUF_PLANE0_MODIFIER_LO_EXT,
                            EGLint(b.modifier & 0xffffffff),
                            EGL_DMA_BUF_PLANE0_MODIFIER_HI_EXT,
                            EGLint(b.modifier >> 32),
                            EGL_NONE};
        EGLImageKHR image = createImage(m_display, EGL_NO_CONTEXT, EGL_LINUX_DMA_BUF_EXT, nullptr, a);
        close(fds[i]);
        if (image == EGL_NO_IMAGE_KHR) {
            ok = false;
            continue;
        }
        GLuint texture;
        glGenTextures(1, &texture);
        glBindTexture(GL_TEXTURE_2D, texture);
        target(GL_TEXTURE_2D, image);
        genFramebuffers(1, &m_fbos[i]);
        bindFramebuffer(GL_FRAMEBUFFER, m_fbos[i]);
        attach(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, texture, 0);
        ok = ok && status(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE;
    }
    return ok;
}

void Importer::wait(int fd)
{
    const EGLint a[] = {EGL_SYNC_NATIVE_FENCE_FD_ANDROID, fd, EGL_NONE};
    EGLSyncKHR s = fn<PFNEGLCREATESYNCKHRPROC>("eglCreateSyncKHR")(m_display, EGL_SYNC_NATIVE_FENCE_ANDROID, a);
    if (s == EGL_NO_SYNC_KHR) {
        close(fd);
        return;
    }
    fn<PFNEGLWAITSYNCKHRPROC>("eglWaitSyncKHR")(m_display, s, 0);
    fn<PFNEGLDESTROYSYNCKHRPROC>("eglDestroySyncKHR")(m_display, s);
}

void Importer::readRows(uint32_t index, const uint32_t rows[4], uint8_t *out)
{
    fn<PFNGLBINDFRAMEBUFFERPROC>("glBindFramebuffer")(GL_READ_FRAMEBUFFER, m_fbos[index]);
    for (int k = 0; k < 4; k++)
        glReadPixels(0, GLint(rows[k]), GLsizei(m_width), 1, GL_RGBA, GL_UNSIGNED_BYTE, out + size_t(k) * m_width * 4);
}

int Importer::fence()
{
    EGLSyncKHR s = fn<PFNEGLCREATESYNCKHRPROC>("eglCreateSyncKHR")(m_display, EGL_SYNC_NATIVE_FENCE_ANDROID, nullptr);
    glFlush();
    if (s == EGL_NO_SYNC_KHR)
        return -1;
    const int fd = fn<PFNEGLDUPNATIVEFENCEFDANDROIDPROC>("eglDupNativeFenceFDANDROID")(m_display, s);
    fn<PFNEGLDESTROYSYNCKHRPROC>("eglDestroySyncKHR")(m_display, s);
    return fd;
}

} // namespace headless
