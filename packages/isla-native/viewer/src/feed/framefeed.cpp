// FrameFeed: sets and frames queued under the item's lock, fences waited for on the GUI thread, the node fitted and filtered on the render thread, and its report.
#include "framefeed.h"

#include "eglkit.h"

#include <QtQuick/qquickitem.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgrendererinterface.h>

#include <algorithm>
#include <cmath>
#include <fcntl.h>
#include <unistd.h>

namespace {

// `size` fitted inside `bounds`, aspect kept, centred.
QRectF fitted(const QRectF &bounds, QSizeF size)
{
    if (size.isEmpty() || bounds.isEmpty())
        return bounds;
    const qreal s = std::min(bounds.width() / size.width(), bounds.height() / size.height());
    const QSizeF out = size * s;
    return QRectF(bounds.center() - QPointF(out.width() / 2, out.height() / 2), out);
}

} // namespace

// Not the item's child: the item holds it as a member.
FrameFeed::FrameFeed(QQuickItem *item) : m_item(item) {}

FrameFeed::~FrameFeed()
{
    m_wait.reset();
}

void FrameFeed::addSet(const Layout &layout, FdList &fds, ChannelPtr channel)
{
    // Copies of the dmabufs, for their implicit fences (FenceWait).
    m_dmabufs = FdList();
    for (int i = 0; layout.dmabuf && i < fds.count(); i++)
        m_dmabufs.data()[(*m_dmabufs.countPtr())++] = fcntl(fds.at(i), F_DUPFD_CLOEXEC, 0);
    m_memfd = !layout.dmabuf;
    m_channel = channel;
    QMutexLocker lock(&m_lock);
    m_handoff.set = Handoff::NewSet{++m_gen, layout, std::move(fds), std::move(channel)};
    m_lastGen = m_gen;
    m_item->update();
}

void FrameFeed::addFrame(quint32 index, qint64 timeUs, int fence)
{
    if (m_wait) {
        m_wait.reset();
        release(m_waitIndex);
    }
    auto wait = std::make_unique<FenceWait>(fence, m_memfd ? -1 : m_dmabufs.at(int(index)), [this, index, timeUs] {
        m_wait.reset();
        deliver(index, timeUs);
    });
    if (!wait->pending())
        return deliver(index, timeUs);
    m_wait = std::move(wait);
    m_waitIndex = index;
}

void FrameFeed::deliver(quint32 index, qint64 timeUs)
{
    {
        QMutexLocker lock(&m_lock);
        // A frame the screen never took: its buffer goes straight back.
        if (m_handoff.frame && m_handoff.frame->gen == m_lastGen)
            release(m_handoff.frame->index);
        m_handoff.frame = Handoff::Frame{m_lastGen, index};
    }
    m_item->update();
    emit delivered(timeUs);
}

void FrameFeed::release(quint32 index)
{
    wallproto::Packet p = wallproto::make(wallproto::Release);
    p.index = index;
    if (m_channel)
        m_channel->send(p);
}

void FrameFeed::stop(bool trim)
{
    m_wait.reset();
    m_dmabufs = FdList();
    m_channel.reset();
    {
        QMutexLocker lock(&m_lock);
        m_handoff.set.reset();
        if (trim && m_lastGen > 0)
            m_handoff.trimGen = m_lastGen;
    }
    m_item->update();
}

void FrameFeed::fellBack()
{
    // The dmabufs are the player's again: nothing of them is released.
    m_wait.reset();
    m_dmabufs = FdList();
    m_lastGen = 0;
    QMutexLocker lock(&m_lock);
    m_handoff.frame.reset();
}

void FrameFeed::clear()
{
    stop(false);
    m_epoch++;
    m_lastGen = 0;
    m_shown = false;
    {
        QMutexLocker lock(&m_lock);
        m_handoff.frame.reset();
        m_handoff.trimGen = 0;
        m_handoff.clear = true;
    }
    m_item->update();
}

QSGNode *FrameFeed::paint(QSGNode *old, QQuickWindow *window, const QRectF &bounds, qreal scale)
{
    RenderReport report;
    report.epoch = m_epoch;
    if (!window || window->rendererInterface()->graphicsApi() != QSGRendererInterface::OpenGL) {
        report.notGl = window != nullptr;
    } else {
        QMutexLocker lock(&m_lock);
        if (m_handoff.clear) {
            m_handoff.clear = false;
            delete old;
            old = nullptr;
        }
        if (m_minor == 0)
            report.minor = EglKit::renderMinor();
        auto *node = old ? static_cast<VideoNode *>(old) : new VideoNode(window);
        node->apply(m_handoff, window, bounds, &report);
        if (QSGTexture *tex = node->texture()) {
            const QRectF rect = fitted(bounds, tex->textureSize());
            node->setRect(rect);
            // One texel to one device pixel, or above 2x: sampled nearest.
            const double zoom = scale > 0 ? rect.width() * scale / tex->textureSize().width() : 0;
            const bool crisp = zoom > 2.0 || std::abs(zoom - 1) <= 1e-6;
            node->setFiltering(crisp ? QSGTexture::Nearest : QSGTexture::Linear);
        }
        old = node;
    }
    report.shown = report.shown && !m_shown;
    if (report.minor || report.failedGen || report.notGl || report.shown)
        QMetaObject::invokeMethod(this, [this, report] { onReport(report); }, Qt::QueuedConnection);
    return old;
}

QSGTexture *FrameFeed::textureOf(QSGNode *node)
{
    return node ? static_cast<VideoNode *>(node)->texture() : nullptr;
}

void FrameFeed::onReport(const RenderReport &r)
{
    if (r.notGl) {
        qWarning("isla: Isla Viewer needs Qt Quick on OpenGL");
        emit notGl();
        return;
    }
    if (r.minor && !m_minor) {
        m_minor = r.minor;
        emit minorKnown();
    }
    if (r.failedGen && r.failedGen == m_lastGen)
        emit importFailed(r.failedGen);
    if (r.shown && r.epoch == m_epoch && !m_shown) {
        m_shown = true;
        emit firstShown();
    }
}
