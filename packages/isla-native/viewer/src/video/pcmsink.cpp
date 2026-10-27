// PcmSink: the pipe watched by a notifier, whole frames pushed into the sink while it has room, a short wait when it is full, pause, flush and the latency.
#include "pcmsink.h"

#include "wallproto.h"

#include <QtCore/qsocketnotifier.h>
#include <QtMultimedia/qaudioformat.h>
#include <QtMultimedia/qaudiosink.h>

#include <algorithm>
#include <sys/ioctl.h>
#include <unistd.h>

namespace {

// Per notifier turn at most, fair to the rest of the shell.
constexpr int kReadsPerTurn = 8;

} // namespace

PcmSink::PcmSink(QObject *parent) : QObject(parent)
{
    m_retry.setSingleShot(true);
    m_retry.setInterval(int(kSinkBytes * 1000 / kBytesPerSecond / 4));
    connect(&m_retry, &QTimer::timeout, this, [this] {
        if (m_watch && !m_paused)
            m_watch->setEnabled(true);
        pump();
    });
}

PcmSink::~PcmSink()
{
    stop();
}

void PcmSink::start(int fd)
{
    stop();
    m_fd = fd;
    m_watch = new QSocketNotifier(fd, QSocketNotifier::Read, this);
    m_watch->setEnabled(!m_paused);
    connect(m_watch, &QSocketNotifier::activated, this, &PcmSink::pump);
    // Opened on the first unpause: Qt's PipeWire sink suspended while its
    // stream still connects never streams after its resume (Qt 6.11).
    if (!m_paused)
        openSink();
}

void PcmSink::openSink()
{
    QAudioFormat format;
    format.setSampleRate(int(wallproto::kPcmRate));
    format.setChannelCount(int(wallproto::kPcmChannels));
    format.setSampleFormat(QAudioFormat::Int16);
    m_sink = new QAudioSink(format, this);
    m_sink->setBufferSize(kSinkBytes);
    m_sink->setVolume(m_volume);
    // Idle while playing and the player still writes: the sink ran dry.
    connect(m_sink, &QAudioSink::stateChanged, this, [this](QtAudio::State state) {
        if (state == QtAudio::IdleState && !m_paused && !m_eof && m_sink->processedUSecs() > 0) {
            m_underruns++;
            emit underrunsChanged();
        }
    });
    m_device = m_sink->start();
    if (!m_device)
        noSound();
}

// No output could start (no sound server, none by default): the video
// goes on without sound. The pipe's read end closes, so the player's
// writes fail with EPIPE (ignored; mpv's ao=pcm drops them and the video
// keeps its own clock), and no notifier is left firing on a full pipe.
void PcmSink::noSound()
{
    stop();
}

void PcmSink::closeSink()
{
    if (!m_sink)
        return;
    m_sink->stop();
    delete m_sink;
    m_sink = nullptr;
    m_device = nullptr;
}

void PcmSink::stop()
{
    m_retry.stop();
    if (m_watch) {
        m_watch->setEnabled(false);
        delete m_watch;
        m_watch = nullptr;
    }
    closeSink();
    m_pending.clear();
    if (m_fd >= 0)
        close(m_fd);
    m_fd = -1;
    m_eof = false;
}

void PcmSink::setVolume(qreal volume)
{
    m_volume = std::clamp<qreal>(volume, 0, 1);
    if (m_sink)
        m_sink->setVolume(m_volume);
}

// Paused, nothing reads or waits: the player writes nothing either. A
// sink that never streamed is closed rather than suspended (see start()).
void PcmSink::setPaused(bool paused)
{
    if (m_paused == paused)
        return;
    m_paused = paused;
    if (paused) {
        m_retry.stop();
        if (m_sink && m_sink->processedUSecs() > 0)
            m_sink->suspend();
        else
            closeSink();
    } else if (m_fd >= 0) {
        m_sink ? m_sink->resume() : openSink();
    }
    if (m_watch)
        m_watch->setEnabled(!paused);
    if (!paused)
        pump();
}

void PcmSink::flush()
{
    drainPipe();
    m_pending.clear();
    if (!m_sink)
        return;
    if (m_paused) {
        closeSink();
        return;
    }
    m_sink->stop();
    m_device = m_sink->start();
    if (!m_device)
        noSound();
}

void PcmSink::drainPipe()
{
    char buf[4096];
    for (int i = 0; i < kPipeBytes / int(sizeof buf) + 1 && read(m_fd, buf, sizeof buf) > 0; i++) {
    }
}

void PcmSink::pump()
{
    if (!m_device || m_fd < 0 || m_paused)
        return;
    char buf[kPipeBytes];
    for (int turn = 0; turn < kReadsPerTurn; turn++) {
        const qsizetype whole = m_pending.size() & ~qsizetype(3);
        if (whole > 0) {
            const qint64 n = m_device->write(m_pending.constData(), whole);
            if (n > 0)
                m_pending.remove(0, n);
        }
        const qint64 room = std::min<qint64>(m_sink->bytesFree(), sizeof buf) & ~qint64(3);
        if (m_pending.size() >= 4 || room <= 0) {
            // Full: the pipe fills meanwhile, which holds the player back.
            m_watch->setEnabled(false);
            m_retry.start();
            return;
        }
        const ssize_t n = read(m_fd, buf, size_t(room));
        if (n <= 0) {
            // 0: the player closed its end; else nothing waits now.
            if (n == 0) {
                m_eof = true;
                m_watch->setEnabled(false);
            }
            return;
        }
        if (tap)
            tap(buf, n, m_pending.size() + (m_sink->bufferSize() - m_sink->bytesFree()));
        m_pending.append(buf, n);
    }
}

qint64 PcmSink::latencyUs() const
{
    if (!m_sink)
        return 0;
    int inPipe = 0;
    if (ioctl(m_fd, FIONREAD, &inPipe) != 0)
        inPipe = 0;
    const qint64 bytes = inPipe + m_pending.size() + (m_sink->bufferSize() - m_sink->bytesFree());
    return bytes * 1000000 / kBytesPerSecond + kGraphLatencyUs;
}
