// BufferSet: one Buffers packet's frames as Qt Quick textures on the render thread: the dmabufs as EGLImages, or a memfd's slots uploaded into one texture.
#pragma once

#include <QtCore/qsize.h>

#include <memory>
#include <vector>

#include "fdlist.h"

class QQuickWindow;
class QSGTexture;

// What a Buffers packet said, already checked against the size Isla asked
// for (Layout::from).
struct Layout
{
    // Exact: the size asked (Play); Within: any size inside it (View and
    // Watch fit the source in their box).
    enum class Fit { Exact, Within };

    bool dmabuf = true;
    // A memfd's texture gets a mipmap chain on each upload (a picture
    // shown far below its size stays smooth); dmabufs never.
    bool mipmaps = false;
    quint32 width = 0, height = 0, stride = 0, offset = 0, fourcc = 0, count = 0;
    quint64 modifier = 0;

    // The Buffers packet `p` with its fds, when its kinds and sizes hold:
    // dmabufs that are dmabufs, or one sealed memfd big enough for every
    // slot. `ok` false otherwise (the player is then killed).
    static Layout from(const wallproto::Packet &p, const FdList &fds, QSize asked, bool *ok, Fit fit = Fit::Exact);
    quint64 bytes() const { return quint64(stride) * height * count; }
};

// Render thread only, Qt's GL context current, created and destroyed
// there. A memfd's rows are top row first, 4 bytes a pixel.
class BufferSet
{
public:
    // Null when a dmabuf does not import (Isla then asks for the memfd)
    // or the memfd does not map. Takes the fds it keeps.
    static std::unique_ptr<BufferSet> create(const Layout &layout, FdList &fds, QQuickWindow *window,
                                             ChannelPtr channel);
    ~BufferSet();

    bool dmabuf() const { return m_layout.dmabuf; }
    quint32 count() const { return m_layout.count; }
    // The texture showing buffer or slot `i` (a memfd copies it in first).
    QSGTexture *show(quint32 i);
    // Tells the player Isla no longer reads buffer `i`: with a fence for
    // the GL work queued so far when `fenced` (a dmabuf just replaced on
    // screen), without one when nothing sampled it.
    void release(quint32 i, bool fenced);
    // The player is gone: frees every buffer but `i` (a dmabuf set), or
    // the mapping (a memfd's texture keeps the last slot).
    void keepOnly(quint32 i);

private:
    BufferSet(const Layout &layout, ChannelPtr channel);

    Layout m_layout;
    ChannelPtr m_channel;
    std::vector<unsigned> m_gl;
    std::vector<void *> m_images;
    std::vector<QSGTexture *> m_textures;
    const unsigned char *m_map = nullptr;
};
