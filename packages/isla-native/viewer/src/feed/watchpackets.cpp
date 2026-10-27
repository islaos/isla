// WatchLink's packets: Ready, Buffers and Frames through WatchIntake into the feed, Position on, an Error final, the memfd fallback, and breaches killed.
#include "watchlink.h"

#include "viewerrors.h"

#include <QtCore/qdebug.h>

#include <ctime>
#include <unistd.h>

namespace {

qint64 nowNs()
{
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return qint64(t.tv_sec) * 1000000000 + t.tv_nsec;
}

} // namespace

void WatchLink::onPacket(const wallproto::Packet &p, FdList &fds)
{
    switch (p.kind) {
    case wallproto::Ready:
        return onReady(p);
    case wallproto::Buffers:
        return onBuffers(p, fds);
    case wallproto::Frame:
        return onFrame(p, fds);
    case wallproto::Position:
        if (m_intake->position(p, nowNs()) != wallproto::Verdict::Accept)
            return breach("a Position out of order or too often");
        emit position(p.code, p.timeUs);
        return;
    case wallproto::Error: {
        const bool picture = m_options.picture;
        quit(true);
        emit failed(ViewErrors::name(p.code, picture), ViewErrors::limit(p, picture));
        return;
    }
    default:
        breach("a packet Watch never sends");
    }
}

void WatchLink::onReady(const wallproto::Packet &p)
{
    if (m_intake->ready(p) != wallproto::Verdict::Accept)
        return breach("a Ready out of order");
    m_ready = true;
    emit ready(p);
    sendPending();
}

void WatchLink::onBuffers(const wallproto::Packet &p, FdList &fds)
{
    bool ok = false;
    const Layout layout = Layout::from(p, fds, m_options.box, &ok, Layout::Fit::Within);
    if (!ok || m_intake->buffers(p) != wallproto::Verdict::Accept)
        return breach(ok ? "a Buffers out of order" : "buffers of the wrong kind or size");
    m_feed->addSet(layout, fds, m_player->channel());
}

void WatchLink::onFrame(const wallproto::Packet &p, FdList &fds)
{
    const int fence = fds.take(0);
    const auto verdict = m_intake->frame(p, fence >= 0, nowNs());
    if (verdict != wallproto::Verdict::Accept || (fence >= 0 && !wallproto::isSyncFile(fence))) {
        if (fence >= 0)
            close(fence);
        // A Drop: a dmabuf frame after the Fallback, before the memfd's
        // Buffers; the player let go of those buffers with the Fallback.
        if (verdict != wallproto::Verdict::Drop)
            breach("a Frame out of order, unfenced or too fast");
        return;
    }
    m_feed->addFrame(p.index, p.timeUs, fence);
}

// Prerolled: Play now when `playing`.
void WatchLink::onDelivered()
{
    m_firstFrame.stop();
    if (m_prerolled)
        return;
    m_prerolled = true;
    sendPending();
}

void WatchLink::onImportFailed(quint64 gen)
{
    if (!m_player || gen != m_feed->lastGen())
        return;
    qInfo("isla: a viewer player's buffers did not import (%s)", m_fellBack ? "memfd" : "dmabuf, asking for a memfd");
    if (m_fellBack) {
        quit(true);
        emit failed(QStringLiteral("gpu"), {});
        return;
    }
    m_fellBack = m_player->send(wallproto::make(wallproto::Fallback));
    m_intake->fallbackSent();
    m_feed->fellBack();
    m_firstFrame.start();
}

// The player broke the protocol: killed, and handled as a crash.
void WatchLink::breach(const char *why)
{
    qWarning().noquote() << "isla: viewer player (" + m_tag + ") sent" << why;
    if (m_player)
        m_player->kill();
    quit(true);
    emit crashed();
}
