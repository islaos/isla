// PcmSink: a Watch player's sound, raw PCM read from its pipe and pushed into a QAudioSink on the default output, nothing parsed.
#pragma once

#include <QtCore/qbytearray.h>
#include <QtCore/qobject.h>
#include <QtCore/qtimer.h>

#include <functional>

class QAudioSink;
class QIODevice;
class QSocketNotifier;

// s16le, 48 kHz, stereo (wallproto::kPcmRate, kPcmChannels): any bytes
// are samples, only whole frames (4 bytes) go to the sink. The pipe is
// read while the sink has room; when it is full, reading waits a quarter
// of the sink's buffer, so the pipe fills and paces the player. Nothing
// runs while the pipe is quiet. When no output starts, the pipe closes
// and the video plays on without sound. GUI thread.
class PcmSink : public QObject
{
    Q_OBJECT

public:
    static constexpr int kPipeBytes = 16384;
    static constexpr qint64 kBytesPerSecond = 48000 * 4;
    // The sink's own buffer: 100 ms.
    static constexpr qsizetype kSinkBytes = kBytesPerSecond / 10;
    // PipeWire's own graph latency after the sink's buffer: its default
    // quantum (1024 frames at 48 kHz). QAudioSink does not report it.
    static constexpr qint64 kGraphLatencyUs = 21333;
    // The latency with the pipe and the sink full, the player's steady
    // state (it writes as fast as it is read): the first audio delay.
    static constexpr qint64 kFullLatencyUs = (kPipeBytes + kSinkBytes) * 1000000 / kBytesPerSecond + kGraphLatencyUs;

    explicit PcmSink(QObject *parent = nullptr);
    ~PcmSink() override;

    // Takes `fd`, the pipe's read end (non-blocking); plays what comes.
    void start(int fd);
    void stop();
    bool running() const { return m_fd >= 0; }
    // 0..1, mute included.
    void setVolume(qreal volume);
    void setPaused(bool paused);
    // A seek: what waits in the pipe and the sink is dropped.
    void flush();
    // The sound written but not heard yet (the pipe, the sink's buffer).
    qint64 latencyUs() const;
    int underruns() const { return m_underruns; }
    // Dev only (SyncProbe): each read, with the bytes queued ahead of it.
    std::function<void(const char *, qsizetype, qint64)> tap;

signals:
    void underrunsChanged();

private:
    void openSink();
    void closeSink();
    void noSound();
    void pump();
    void drainPipe();

    int m_fd = -1;
    QAudioSink *m_sink = nullptr;
    QIODevice *m_device = nullptr;
    QSocketNotifier *m_watch = nullptr;
    QTimer m_retry;
    QByteArray m_pending;
    qreal m_volume = 1;
    bool m_paused = false, m_eof = false;
    int m_underruns = 0;
};
