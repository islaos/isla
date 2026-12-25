// ViewVideo's player side: the file opened off the GUI thread, it and the sound pipe into a Watch player, its Ready and Positions, the sound's sampling (offset, latency, audio delay) and the end.
#include "viewvideo.h"

#include "fileopen.h"
#include "viewerrors.h"
#include "windowclock.h"

#include <QtCore/qdebug.h>
#include <QtQuick/qquickwindow.h>

#include <cmath>
#include <fcntl.h>
#include <unistd.h>

namespace {

// A pipe for the sound, small so the latency stays bounded: the read end
// non-blocking (Isla's), the write end for the player. False on failure.
bool soundPipe(int fds[2])
{
    if (pipe2(fds, O_CLOEXEC) != 0)
        return false;
    fcntl(fds[0], F_SETPIPE_SZ, PcmSink::kPipeBytes);
    fcntl(fds[0], F_SETFL, fcntl(fds[0], F_GETFL) | O_NONBLOCK);
    return true;
}

} // namespace

// The file opens on a worker (a stalled mount holds no GUI thread); a
// source change or a stop meanwhile drops the answer.
void ViewVideo::start()
{
    const quint64 generation = ++m_openGeneration;
    m_opening = true;
    FileOpen::start(this, m_source, ViewErrors::media(), [this, generation](VideoFile &file) {
        if (generation != m_openGeneration)
            return;
        m_opening = false;
        onFile(file);
    });
}

void ViewVideo::onFile(const VideoFile &file)
{
    if (!file.error().isEmpty())
        return fail(file.error(),
                    file.error() == QLatin1String("too-large") ? ViewErrors::fileLimit(file.size()) : QString());
    if (pixels().isEmpty())
        return refresh(); // shrunk to nothing meanwhile: wait for a size
    closePcm();
    m_picture = MediaMagic::picture(file.kind());
    int pipe[2] = {-1, -1};
    if (!soundPipe(pipe))
        return fail(QStringLiteral("crashed"));
    WatchLink::Options o;
    o.box = pixels();
    o.minor = m_feed.minor();
    o.startUs = m_posUs;
    o.picture = m_picture;
    m_link.setLoop(m_loop);
    m_link.setSpeed(quint32(std::lround(m_speed * 1000)));
    // Before Play, so it holds from the start (mpv aligns there and at
    // every seek); sample() follows the measured latency after.
    m_link.setAudioDelay(-(PcmSink::kFullLatencyUs / 10000) * 10000);
    m_link.setPlaying(m_playing);
    const bool started = m_link.start(file, o, pipe[1]);
    close(pipe[1]);
    if (!started) {
        close(pipe[0]);
        return fail(QStringLiteral("unavailable"));
    }
    m_pcmFd = pipe[0];
    watchScale();
}

// An ancestor's scale animation (the body's reveal) moves no geometry of
// this item, yet changes its device pixels: without uiScale, for a while
// after a start, each of the window's frames compares the box, and a new
// one restarts the player through m_settle once it stops moving. With
// uiScale the box never follows that scale, so nothing watches.
void ViewVideo::watchScale()
{
    disconnect(m_scaleWatch);
    if (!window() || m_uiScale > 0)
        return;
    m_watched = m_link.box();
    m_scaleWatch = connect(window(), &QQuickWindow::afterAnimating, this, [this] {
        const QSize now = pixels();
        if (now == m_watched)
            return;
        m_watched = now;
        if (m_link.running() && now != m_link.box())
            m_settle.start();
    });
    m_scaleWatchEnd.start();
}

void ViewVideo::stopAll()
{
    ++m_openGeneration;
    m_opening = false;
    m_settle.stop();
    m_sampler.stop();
    m_scaleWatchEnd.stop();
    disconnect(m_scaleWatch);
    m_link.quit(true);
    m_sink.stop();
    closePcm();
}

// The pipe's read end Ready never took: a player that quit before it
// (a resize, a stop) leaves it here.
void ViewVideo::closePcm()
{
    if (m_pcmFd >= 0)
        close(m_pcmFd);
    m_pcmFd = -1;
}

void ViewVideo::onReady(const wallproto::Packet &p)
{
    const bool picture = (p.flags & wallproto::kReadyImage) != 0;
    m_videoSize = QSize(int(p.width), int(p.height));
    m_durationUs = p.timeUs;
    m_codec = ViewErrors::codecName(p.code, picture);
    m_fps = p.fpsMilli / 1000.0;
    m_decoderUsed = p.decoder == wallproto::DecoderGpu ? QStringLiteral("gpu") : QStringLiteral("cpu");
    m_hasAudio = (p.flags & wallproto::kReadyAudio) != 0;
    emit factsChanged();
    if (m_hasAudio && m_pcmFd >= 0) {
        m_sink.setPaused(!m_playing);
        m_sink.start(m_pcmFd);
        applyVolume();
        m_pcmFd = -1; // the sink's now
    }
    closePcm();
}

void ViewVideo::onPosition(quint32 state, qint64 timeUs)
{
    if (state == wallproto::StateSeeked) {
        // The sound restarts at the new time; what waits is the old one's.
        m_sink.flush();
        state = m_state == wallproto::StateEnded ? (m_playing ? wallproto::StatePlaying : wallproto::StatePaused)
                                                 : m_state;
    }
    setPosition(timeUs, state);
    const bool playing = state == wallproto::StatePlaying;
    // The sink follows the wish to play, not the player's state: closed
    // on the preroll's Paused, a full pipe would hold the player's Play.
    m_sink.setPaused(!m_playing || state == wallproto::StateEnded);
    if (playing && m_hasAudio && !m_sampler.isActive())
        m_sampler.start();
    else if (!playing)
        m_sampler.stop();
}

// Once a second while playing with sound: the audio delay that covers the
// sound's latency (only changes go out), and the dev numbers. The real
// offset is SyncProbe's (a test clip's flashes and beeps).
void ViewVideo::sample()
{
    const qint64 latency = m_sink.latencyUs();
    m_link.setAudioDelay(-(latency / 10000) * 10000);
    emit devChanged();
}

void ViewVideo::fail(const QString &error, const QString &limit)
{
    qWarning().noquote() << "isla: Isla Viewer cannot play" << m_source << ":" << error << limit;
    stopAll();
    m_error = error;
    m_limit = limit;
    m_status = QStringLiteral("error");
    emit statusChanged();
}
