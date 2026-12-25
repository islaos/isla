// VideoWallpaper's player side: Open with the checked file, every packet through PlayIntake, frames handed on once their fences signal, Error and unexpected ends with their restarts.
#include "videowallpaper.h"

#include "videoerrors.h"
#include "videofile.h"

#include <QtCore/qdebug.h>

#include <cmath>
#include <ctime>
#include <fcntl.h>
#include <iterator>
#include <unistd.h>

namespace {

// Waits before a restart, after the first, second and third unexpected end.
constexpr int kBackoffMs[] = {1000, 4000, 15000};

qint64 nowNs()
{
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return qint64(t.tv_sec) * 1000000000 + t.tv_nsec;
}

} // namespace

void VideoWallpaper::start()
{
    VideoFile file = VideoFile::open(m_source);
    if (m_identity != file.identity()) {
        m_identity = file.identity();
        emit posterKeyChanged();
    }
    if (!file.error().isEmpty()) {
        fail(file.error(), file.error() == QLatin1String("too-large") ? QStringLiteral("size") : QString());
        return;
    }
    m_player = PlayerProcess::start(
        m_minor, QStringLiteral("wallpaper"), [this](const wallproto::Packet &p, FdList &fds) { onPacket(p, fds); },
        [this](bool malformed) { onEnd(malformed); });
    if (!m_player) {
        fail(QStringLiteral("unavailable"));
        return;
    }
    if (m_limited != m_player->limited()) {
        m_limited = m_player->limited();
        emit factsChanged();
    }
    const QSize px = pixels();
    wallproto::Packet open = wallproto::make(wallproto::Open);
    open.mode = wallproto::ModePlay;
    open.decoder = m_decoder == QLatin1String("gpu")   ? wallproto::DecoderGpu
                   : m_decoder == QLatin1String("cpu") ? wallproto::DecoderCpu
                                                       : wallproto::DecoderAuto;
    open.width = quint32(px.width());
    open.height = quint32(px.height());
    open.flags = wallproto::kFlagPreroll | (m_cap30 ? wallproto::kFlagCap30 : 0);
    open.device = quint32(m_minor);
    open.timeUs = m_resumeUs;
    const int fd = file.fd();
    m_player->send(open, &fd, 1);
    m_intake.emplace(open.width, open.height);
    m_playerSize = px;
    m_prerolled = false;
    m_sentPlay = false;
    m_fellBack = false;
    m_lastBuffers = 0;
    m_firstFrame.start();
    if (!m_hasFrame)
        setStatus(QStringLiteral("loading"));
}

// The player ends now; with `trim`, only the buffer on screen stays.
void VideoWallpaper::stopPlayer(bool trim)
{
    if (!m_player)
        return;
    m_wait.reset();
    m_dmabufs = FdList();
    m_firstFrame.stop();
    m_player.reset();
    m_intake.reset();
    {
        // A set of this player not imported yet never will be.
        QMutexLocker lock(&m_lock);
        m_handoff.set.reset();
        if (trim && m_lastBuffers > 0)
            m_handoff.trimGen = m_lastBuffers;
    }
    update();
}

void VideoWallpaper::onPacket(const wallproto::Packet &p, FdList &fds)
{
    switch (p.kind) {
    case wallproto::Ready: {
        if (m_intake->ready(p) != wallproto::Verdict::Accept)
            return breach("a Ready out of order");
        const qreal fps = p.fpsMilli / 1000.0;
        m_fps = m_cap30 && fps > 30.5 ? fps / std::ceil(fps / 30.5) : fps;
        m_decoderUsed = p.decoder == wallproto::DecoderGpu ? QStringLiteral("gpu") : QStringLiteral("cpu");
        emit factsChanged();
        return;
    }
    case wallproto::Buffers:
        return onBuffers(p, fds);
    case wallproto::Frame:
        return onFrame(p, fds);
    default:
        fail(errorName(p.code), limitOf(p));
    }
}

void VideoWallpaper::onBuffers(const wallproto::Packet &p, FdList &fds)
{
    bool ok = false;
    const Layout layout = Layout::from(p, fds, m_playerSize, &ok);
    if (!ok || m_intake->buffers(p) != wallproto::Verdict::Accept)
        return breach(ok ? "a Buffers out of order" : "buffers of the wrong kind or size");
    // Copies of the dmabufs, for their implicit fences (FenceWait).
    m_dmabufs = FdList();
    for (int i = 0; layout.dmabuf && i < fds.count(); i++)
        m_dmabufs.data()[(*m_dmabufs.countPtr())++] = fcntl(fds.at(i), F_DUPFD_CLOEXEC, 0);
    QMutexLocker lock(&m_lock);
    m_handoff.set = Handoff::NewSet{++m_gen, layout, std::move(fds), m_player->channel()};
    m_lastBuffers = m_gen;
    update();
}

void VideoWallpaper::onFrame(const wallproto::Packet &p, FdList &fds)
{
    const int fence = fds.take(0);
    const auto verdict = m_intake->frame(p, fence >= 0, nowNs());
    if (verdict != wallproto::Verdict::Accept || (fence >= 0 && !wallproto::isSyncFile(fence))) {
        if (fence >= 0)
            close(fence);
        // A Drop: a dmabuf frame after the Fallback, before the memfd's
        // Buffers; the player let go of those buffers with the Fallback.
        if (verdict != wallproto::Verdict::Drop)
            breach(fence >= 0 && verdict == wallproto::Verdict::Accept ? "a fence that is no sync_file"
                                                                       : "a Frame out of order, unfenced or too fast");
        return;
    }
    // The newest frame goes to the render thread once its render is done
    // (FenceWait), so the render thread never waits on a fence; one still
    // waiting is replaced, its buffer given back.
    if (m_wait) {
        m_wait.reset();
        release(m_waitIndex);
    }
    const quint32 index = p.index;
    const qint64 timeUs = p.timeUs;
    auto wait
        = std::make_unique<FenceWait>(fence, m_intake->memfd() ? -1 : m_dmabufs.at(int(index)), [this, index, timeUs] {
              m_wait.reset();
              deliver(index, timeUs);
          });
    if (!wait->pending())
        return deliver(index, timeUs);
    m_wait = std::move(wait);
    m_waitIndex = index;
}

void VideoWallpaper::deliver(quint32 index, qint64 timeUs)
{
    m_firstFrame.stop();
    {
        QMutexLocker lock(&m_lock);
        // A frame the screen never took: its buffer goes straight back.
        if (m_handoff.frame && m_handoff.frame->gen == m_lastBuffers)
            release(m_handoff.frame->index);
        m_handoff.frame = Handoff::Frame{m_lastBuffers, index};
    }
    update();
    m_resumeUs = timeUs;
    if (m_prerolled)
        return;
    // Prerolled: Play now, or (with no frame on screen yet) once the
    // render pass shows it (onReport).
    m_prerolled = true;
    refresh();
}

void VideoWallpaper::release(quint32 index)
{
    wallproto::Packet p = wallproto::make(wallproto::Release);
    p.index = index;
    if (m_player)
        m_player->send(p);
}

// The player broke the protocol (or showed nothing in time): killed, and
// handled as a crash.
void VideoWallpaper::breach(const char *why)
{
    qWarning().noquote() << "isla: video wallpaper player for" << m_source << "sent" << why;
    if (m_player)
        m_player->kill();
    onEnd(true);
}

// The player ended without being asked: a crash, or a malformed packet.
void VideoWallpaper::onEnd(bool malformed)
{
    if (malformed)
        qWarning().noquote() << "isla: video wallpaper player for" << m_source << "misbehaved";
    stopPlayer(true);
    if (m_restarts >= int(std::size(kBackoffMs))) {
        fail(QStringLiteral("crashed"));
        return;
    }
    m_backoff.start(kBackoffMs[m_restarts++]);
    setStatus(m_hasFrame ? QStringLiteral("paused") : QStringLiteral("loading"));
}

void VideoWallpaper::fail(const QString &error, const QString &limit)
{
    qWarning().noquote() << "isla: video wallpaper" << m_source << "cannot play:" << error << limit;
    stopPlayer(true);
    m_backoff.stop();
    m_error = error;
    m_limit = limit;
    m_status = QStringLiteral("error");
    emit statusChanged();
}
