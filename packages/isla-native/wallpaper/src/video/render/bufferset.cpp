// BufferSet: the Buffers packet's checks, the dmabuf import or memfd mapping, the per-frame texture, the slot upload and Release with or without a fence.
#include "bufferset.h"

#include "eglkit.h"

#include <QtGui/qopenglcontext.h>
#include <QtGui/qopenglfunctions.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgtexture.h>
#include <QtQuick/qsgtexture_platform.h>

#include <algorithm>
#include <sys/mman.h>
#include <unistd.h>

#ifndef GL_TEXTURE_SWIZZLE_A
#define GL_TEXTURE_SWIZZLE_A 0x8E45
#endif
#ifndef GL_UNPACK_ROW_LENGTH
#define GL_UNPACK_ROW_LENGTH 0x0CF2
#endif

Layout Layout::from(const wallproto::Packet &p, const FdList &fds, QSize asked, bool *ok, Fit fit)
{
    Layout l;
    l.dmabuf = p.mode == wallproto::TransportDmabuf;
    l.width = p.width;
    l.height = p.height;
    l.stride = p.stride;
    l.offset = p.offset;
    l.fourcc = p.fourcc;
    l.count = p.index;
    l.modifier = p.modifier;
    // The checks are the protocol's own, Qt-free and fuzzed.
    int raw[wallproto::kMaxFds];
    for (int i = 0; i < fds.count(); i++)
        raw[i] = fds.at(i);
    *ok = wallproto::buffersFit(p, raw, fds.count(), quint32(std::max(0, asked.width())),
                                quint32(std::max(0, asked.height())), fit == Fit::Within);
    return l;
}

BufferSet::BufferSet(const Layout &layout, ChannelPtr channel) : m_layout(layout), m_channel(std::move(channel)) {}

std::unique_ptr<BufferSet> BufferSet::create(const Layout &layout, FdList &fds, QQuickWindow *window,
                                             ChannelPtr channel)
{
    QOpenGLContext *ctx = QOpenGLContext::currentContext();
    if (!ctx || !window)
        return nullptr;
    std::unique_ptr<BufferSet> set(new BufferSet(layout, std::move(channel)));
    const QSize size(int(layout.width), int(layout.height));
    QOpenGLFunctions *f = ctx->functions();
    if (layout.dmabuf) {
        // ISLA_VIDEO_NO_DMABUF=1 (testing) makes every import fail, so the
        // memfd fallback runs on any GPU.
        static const bool noDmabuf = qEnvironmentVariableIntValue("ISLA_VIDEO_NO_DMABUF") == 1;
        if (noDmabuf || !EglKit::canImport())
            return nullptr;
        for (quint32 i = 0; i < layout.count; i++) {
            void *image = nullptr;
            const unsigned tex = EglKit::importDmabuf(fds.at(int(i)), layout.width, layout.height, layout.fourcc,
                                                      layout.stride, layout.offset, layout.modifier, &image);
            if (!tex)
                return nullptr;
            set->m_gl.push_back(tex);
            set->m_images.push_back(image);
            set->m_textures.push_back(
                QNativeInterface::QSGOpenGLTexture::fromNative(tex, window, size, QQuickWindow::TextureIsOpaque));
        }
        // The EGLImages hold the buffers now; the fds close with `fds`.
        return set;
    }
    void *map = mmap(nullptr, layout.bytes(), PROT_READ, MAP_SHARED, fds.at(0), 0);
    if (map == MAP_FAILED)
        return nullptr;
    set->m_map = static_cast<const unsigned char *>(map);
    GLuint tex = 0;
    GLint was = 0;
    f->glGetIntegerv(GL_TEXTURE_BINDING_2D, &was);
    f->glGenTextures(1, &tex);
    f->glBindTexture(GL_TEXTURE_2D, tex);
    f->glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, size.width(), size.height(), 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    f->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, layout.mipmaps ? GL_LINEAR_MIPMAP_LINEAR : GL_LINEAR);
    f->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    // XB24's fourth byte is padding (0): read it as opaque, or a fade
    // (any opacity below 1) blends the frame as if it were transparent.
    f->glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_SWIZZLE_A, GL_ONE);
    f->glBindTexture(GL_TEXTURE_2D, GLuint(was));
    set->m_gl.push_back(tex);
    QQuickWindow::CreateTextureOptions options = QQuickWindow::TextureIsOpaque;
    if (layout.mipmaps)
        options |= QQuickWindow::TextureHasMipmaps;
    QSGTexture *texture = QNativeInterface::QSGOpenGLTexture::fromNative(tex, window, size, options);
    // A plain texture's hasMipmaps() is its mipmap filtering, None until set:
    // without this its chain is never sampled and Qt warns on each picture.
    if (layout.mipmaps)
        texture->setMipmapFiltering(QSGTexture::Linear);
    set->m_textures.push_back(texture);
    return set;
}

BufferSet::~BufferSet()
{
    for (QSGTexture *t : m_textures)
        delete t;
    // Without a current context (the window is going) the context's own
    // end frees the textures and images.
    if (QOpenGLContext *ctx = QOpenGLContext::currentContext()) {
        ctx->functions()->glDeleteTextures(GLsizei(m_gl.size()), m_gl.data());
        for (void *image : m_images)
            EglKit::destroyImage(image);
    }
    if (m_map)
        munmap(const_cast<unsigned char *>(m_map), m_layout.bytes());
}

QSGTexture *BufferSet::show(quint32 i)
{
    if (i >= m_layout.count)
        return nullptr;
    if (m_layout.dmabuf)
        return m_textures[i];
    if (!m_map)
        return m_textures[0];
    QOpenGLFunctions *f = QOpenGLContext::currentContext()->functions();
    GLint was = 0;
    f->glGetIntegerv(GL_TEXTURE_BINDING_2D, &was);
    f->glBindTexture(GL_TEXTURE_2D, m_gl[0]);
    f->glPixelStorei(GL_UNPACK_ALIGNMENT, 4);
    f->glPixelStorei(GL_UNPACK_ROW_LENGTH, GLint(m_layout.stride / 4));
    const unsigned char *slot = m_map + quint64(m_layout.stride) * m_layout.height * i;
    f->glTexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, GLsizei(m_layout.width), GLsizei(m_layout.height), GL_RGBA,
                       GL_UNSIGNED_BYTE, slot);
    if (m_layout.mipmaps)
        f->glGenerateMipmap(GL_TEXTURE_2D);
    f->glPixelStorei(GL_UNPACK_ROW_LENGTH, 0);
    f->glBindTexture(GL_TEXTURE_2D, GLuint(was));
    return m_textures[0];
}

void BufferSet::release(quint32 i, bool fenced)
{
    wallproto::Packet p = wallproto::make(wallproto::Release);
    p.index = i;
    const int fence = fenced ? EglKit::fenceAfterQueued() : -1;
    m_channel->send(p, fence >= 0 ? &fence : nullptr, fence >= 0 ? 1 : 0);
    if (fence >= 0)
        close(fence);
}

void BufferSet::keepOnly(quint32 i)
{
    if (!m_layout.dmabuf) {
        if (m_map)
            munmap(const_cast<unsigned char *>(m_map), m_layout.bytes());
        m_map = nullptr;
        return;
    }
    QOpenGLContext *ctx = QOpenGLContext::currentContext();
    for (quint32 k = 0; k < m_layout.count; k++) {
        if (k == i || !m_textures[k])
            continue;
        delete m_textures[k];
        m_textures[k] = nullptr;
        if (ctx)
            ctx->functions()->glDeleteTextures(1, &m_gl[k]);
        m_gl[k] = 0;
        EglKit::destroyImage(m_images[k]);
        m_images[k] = nullptr;
    }
}
