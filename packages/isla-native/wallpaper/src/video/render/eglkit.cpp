// EglKit: render node lookup, dmabuf import into a GL texture, and the native fence a release carries, through EGL extension entry points.
#include "eglkit.h"

#include <QtCore/qdir.h>
#include <QtCore/qfileinfo.h>
#include <QtGui/qopenglcontext.h>
#include <QtGui/qopenglfunctions.h>

#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <cstring>
#include <sys/stat.h>
#include <sys/sysmacros.h>
#include <unistd.h>

namespace {

#ifndef GL_TEXTURE_SWIZZLE_A
#define GL_TEXTURE_SWIZZLE_A 0x8E45
#endif

using TargetTexture = void (*)(GLenum target, void *image);

template <typename F>
F proc(const char *name)
{
    return reinterpret_cast<F>(eglGetProcAddress(name));
}

bool hasExtension(EGLDisplay dpy, const char *name)
{
    const char *all = dpy == EGL_NO_DISPLAY ? nullptr : eglQueryString(dpy, EGL_EXTENSIONS);
    if (!all)
        return false;
    const size_t n = std::strlen(name);
    for (const char *p = std::strstr(all, name); p; p = std::strstr(p + 1, name))
        if ((p == all || p[-1] == ' ') && (p[n] == ' ' || p[n] == 0))
            return true;
    return false;
}

int minorOf(const char *node)
{
    struct stat st;
    return node && stat(node, &st) == 0 && S_ISCHR(st.st_mode) ? int(minor(st.st_rdev)) : 0;
}

// EGL_EXT_device_query: the display's device and its render node.
int queriedMinor(EGLDisplay dpy)
{
    const auto attrib = proc<PFNEGLQUERYDISPLAYATTRIBEXTPROC>("eglQueryDisplayAttribEXT");
    const auto string = proc<PFNEGLQUERYDEVICESTRINGEXTPROC>("eglQueryDeviceStringEXT");
    EGLAttrib device = 0;
    if (!attrib || !string || !attrib(dpy, EGL_DEVICE_EXT, &device) || !device)
        return 0;
    return minorOf(string(reinterpret_cast<EGLDeviceEXT>(device), EGL_DRM_RENDER_NODE_FILE_EXT));
}

// The first render node whose driver is nvidia when the vendor is NVIDIA,
// else the first that is not.
int vendorMinor(EGLDisplay dpy)
{
    const char *vendor = eglQueryString(dpy, EGL_VENDOR);
    const bool nvidia = vendor && std::strstr(vendor, "NVIDIA");
    const QStringList nodes
        = QDir(QStringLiteral("/dev/dri")).entryList({QStringLiteral("renderD*")}, QDir::System, QDir::Name);
    for (const QString &n : nodes) {
        const QString driver = QFileInfo(QStringLiteral("/sys/class/drm/%1/device/driver").arg(n))
                                   .symLinkTarget()
                                   .section(QLatin1Char('/'), -1);
        if ((driver == QLatin1String("nvidia")) == nvidia)
            return minorOf(QStringLiteral("/dev/dri/%1").arg(n).toLocal8Bit().constData());
    }
    return 0;
}

} // namespace

namespace EglKit {

int renderMinor()
{
    const EGLDisplay dpy = eglGetCurrentDisplay();
    if (dpy == EGL_NO_DISPLAY)
        return 0;
    const int queried = queriedMinor(dpy);
    return queried > 0 ? queried : vendorMinor(dpy);
}

bool canImport()
{
    const EGLDisplay dpy = eglGetCurrentDisplay();
    return hasExtension(dpy, "EGL_EXT_image_dma_buf_import")
           && hasExtension(dpy, "EGL_EXT_image_dma_buf_import_modifiers");
}

unsigned importDmabuf(int fd, uint32_t width, uint32_t height, uint32_t fourcc, uint32_t stride, uint32_t offset,
                      uint64_t modifier, void **image)
{
    const auto create = proc<PFNEGLCREATEIMAGEKHRPROC>("eglCreateImageKHR");
    const auto target = proc<TargetTexture>("glEGLImageTargetTexture2DOES");
    QOpenGLContext *ctx = QOpenGLContext::currentContext();
    *image = nullptr;
    if (!create || !target || !ctx)
        return 0;
    const EGLint attrs[] = {EGL_WIDTH,
                            EGLint(width),
                            EGL_HEIGHT,
                            EGLint(height),
                            EGL_LINUX_DRM_FOURCC_EXT,
                            EGLint(fourcc),
                            EGL_DMA_BUF_PLANE0_FD_EXT,
                            fd,
                            EGL_DMA_BUF_PLANE0_OFFSET_EXT,
                            EGLint(offset),
                            EGL_DMA_BUF_PLANE0_PITCH_EXT,
                            EGLint(stride),
                            EGL_DMA_BUF_PLANE0_MODIFIER_LO_EXT,
                            EGLint(modifier & 0xffffffff),
                            EGL_DMA_BUF_PLANE0_MODIFIER_HI_EXT,
                            EGLint(modifier >> 32),
                            EGL_NONE};
    const EGLImageKHR img = create(eglGetCurrentDisplay(), EGL_NO_CONTEXT, EGL_LINUX_DMA_BUF_EXT, nullptr, attrs);
    if (img == EGL_NO_IMAGE_KHR)
        return 0;
    QOpenGLFunctions *f = ctx->functions();
    GLint was = 0;
    f->glGetIntegerv(GL_TEXTURE_BINDING_2D, &was);
    GLuint tex = 0;
    f->glGenTextures(1, &tex);
    f->glBindTexture(GL_TEXTURE_2D, tex);
    target(GL_TEXTURE_2D, img);
    f->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    f->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    // A wallpaper is opaque whatever alpha its buffer carries.
    f->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_A, GL_ONE);
    const bool ok = f->glGetError() == GL_NO_ERROR;
    f->glBindTexture(GL_TEXTURE_2D, GLuint(was));
    if (!ok) {
        f->glDeleteTextures(1, &tex);
        destroyImage(img);
        return 0;
    }
    *image = img;
    return tex;
}

void destroyImage(void *image)
{
    const auto destroy = proc<PFNEGLDESTROYIMAGEKHRPROC>("eglDestroyImageKHR");
    if (image && destroy)
        destroy(eglGetCurrentDisplay(), image);
}

int fenceAfterQueued()
{
    const EGLDisplay dpy = eglGetCurrentDisplay();
    const auto create = proc<PFNEGLCREATESYNCKHRPROC>("eglCreateSyncKHR");
    const auto destroy = proc<PFNEGLDESTROYSYNCKHRPROC>("eglDestroySyncKHR");
    const auto dup = proc<PFNEGLDUPNATIVEFENCEFDANDROIDPROC>("eglDupNativeFenceFDANDROID");
    QOpenGLContext *ctx = QOpenGLContext::currentContext();
    if (!create || !destroy || !dup || !ctx || !hasExtension(dpy, "EGL_ANDROID_native_fence_sync"))
        return -1;
    const EGLSyncKHR sync = create(dpy, EGL_SYNC_NATIVE_FENCE_ANDROID, nullptr);
    if (sync == EGL_NO_SYNC_KHR)
        return -1;
    ctx->functions()->glFlush();
    const int fd = dup(dpy, sync);
    destroy(dpy, sync);
    return fd;
}

} // namespace EglKit
