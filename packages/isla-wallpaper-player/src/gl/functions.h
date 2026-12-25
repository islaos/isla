// The EGL extension and OpenGL functions Play mode calls, resolved once through eglGetProcAddress.
#pragma once

#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GL/gl.h>
#include <GL/glext.h>
#include <type_traits>

namespace player {

struct Egl
{
    PFNEGLQUERYDEVICESEXTPROC queryDevices;
    PFNEGLQUERYDEVICESTRINGEXTPROC queryDeviceString;
    PFNEGLGETPLATFORMDISPLAYEXTPROC platformDisplay;
    PFNEGLCREATEIMAGEKHRPROC createImage;
    PFNEGLDESTROYIMAGEKHRPROC destroyImage;
    PFNEGLEXPORTDMABUFIMAGEQUERYMESAPROC exportQuery;
    PFNEGLEXPORTDMABUFIMAGEMESAPROC exportImage;
    PFNEGLCREATESYNCKHRPROC createSync;
    PFNEGLDESTROYSYNCKHRPROC destroySync;
    PFNEGLWAITSYNCKHRPROC waitSync;
    PFNEGLDUPNATIVEFENCEFDANDROIDPROC dupNativeFence;

    static const Egl &get()
    {
        static const Egl egl = resolve();
        return egl;
    }

private:
    template <typename T>
    static T fn(const char *name)
    {
        return reinterpret_cast<T>(eglGetProcAddress(name));
    }
    static Egl resolve()
    {
        return {fn<PFNEGLQUERYDEVICESEXTPROC>("eglQueryDevicesEXT"),
                fn<PFNEGLQUERYDEVICESTRINGEXTPROC>("eglQueryDeviceStringEXT"),
                fn<PFNEGLGETPLATFORMDISPLAYEXTPROC>("eglGetPlatformDisplayEXT"),
                fn<PFNEGLCREATEIMAGEKHRPROC>("eglCreateImageKHR"),
                fn<PFNEGLDESTROYIMAGEKHRPROC>("eglDestroyImageKHR"),
                fn<PFNEGLEXPORTDMABUFIMAGEQUERYMESAPROC>("eglExportDMABUFImageQueryMESA"),
                fn<PFNEGLEXPORTDMABUFIMAGEMESAPROC>("eglExportDMABUFImageMESA"),
                fn<PFNEGLCREATESYNCKHRPROC>("eglCreateSyncKHR"),
                fn<PFNEGLDESTROYSYNCKHRPROC>("eglDestroySyncKHR"),
                fn<PFNEGLWAITSYNCKHRPROC>("eglWaitSyncKHR"),
                fn<PFNEGLDUPNATIVEFENCEFDANDROIDPROC>("eglDupNativeFenceFDANDROID")};
    }
};

struct Gl
{
    PFNGLGENTEXTURESEXTPROC genTextures;
    PFNGLBINDTEXTUREEXTPROC bindTexture;
    PFNGLTEXSTORAGE2DPROC texStorage2D;
    PFNGLGENFRAMEBUFFERSPROC genFramebuffers;
    PFNGLBINDFRAMEBUFFERPROC bindFramebuffer;
    PFNGLFRAMEBUFFERTEXTURE2DPROC framebufferTexture2D;
    PFNGLCHECKFRAMEBUFFERSTATUSPROC checkFramebufferStatus;
    void(APIENTRYP flush)();
    void(APIENTRYP pixelStorei)(GLenum, GLint);
    void(APIENTRYP readPixels)(GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, void *);

    static const Gl &get() { return instance(); }
    // With a context current; false when a function is missing.
    static bool load();

private:
    static Gl &instance()
    {
        static Gl gl = {};
        return gl;
    }
};

inline bool Gl::load()
{
    Gl &gl = instance();
    const auto fn = [](auto &slot, const char *name) {
        slot = reinterpret_cast<std::remove_reference_t<decltype(slot)>>(eglGetProcAddress(name));
        return slot != nullptr;
    };
    return fn(gl.genTextures, "glGenTextures") && fn(gl.bindTexture, "glBindTexture")
           && fn(gl.texStorage2D, "glTexStorage2D") && fn(gl.genFramebuffers, "glGenFramebuffers")
           && fn(gl.bindFramebuffer, "glBindFramebuffer") && fn(gl.framebufferTexture2D, "glFramebufferTexture2D")
           && fn(gl.checkFramebufferStatus, "glCheckFramebufferStatus") && fn(gl.flush, "glFlush")
           && fn(gl.pixelStorei, "glPixelStorei") && fn(gl.readPixels, "glReadPixels");
}

} // namespace player
