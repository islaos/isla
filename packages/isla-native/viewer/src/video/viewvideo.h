// ViewVideo: a video (or an animated picture) in Isla Viewer, decoded by a sandboxed Watch player with controls and sound, shown from its frames.
#pragma once

#include <QtCore/qelapsedtimer.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include <memory>

#include "framefeed.h"
#include "pcmsink.h"
#include "syncprobe.h"
#include "watchlink.h"

// The player's box is the item's size in device pixels when it starts; a
// resize settles 300 ms, then a new player starts at the position,
// prerolled, with the old frame on screen until the new one. Sound comes
// through PcmSink; ControlAudioDelay follows its latency. Everything ends
// at `source` empty, hidden, or destroyed: the player gets Quit, the sink
// stops.
class ViewVideo : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(bool playing READ playing WRITE setPlaying NOTIFY playingChanged)
    Q_PROPERTY(qreal volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(bool muted READ muted WRITE setMuted NOTIFY mutedChanged)
    Q_PROPERTY(bool loop READ loop WRITE setLoop NOTIFY loopChanged)
    Q_PROPERTY(qreal speed READ speed WRITE setSpeed NOTIFY speedChanged)
    // The island's interface scale (Theme.ui): the player's box is the
    // item's size times it and the window's pixel ratio, so an ancestor's
    // passing scale (the body's reveal) never sizes the box. 0: the
    // scene's scale as it is.
    Q_PROPERTY(qreal uiScale READ uiScale WRITE setUiScale NOTIFY uiScaleChanged)
    // "", "loading", "ready" or "error"; error and limit as ViewErrors.
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(QString error READ error NOTIFY statusChanged)
    Q_PROPERTY(QString limit READ limit NOTIFY statusChanged)
    Q_PROPERTY(int videoWidth READ videoWidth NOTIFY factsChanged)
    Q_PROPERTY(int videoHeight READ videoHeight NOTIFY factsChanged)
    Q_PROPERTY(int durationMs READ durationMs NOTIFY factsChanged)
    Q_PROPERTY(bool hasAudio READ hasAudio NOTIFY factsChanged)
    Q_PROPERTY(QString codec READ codec NOTIFY factsChanged)
    Q_PROPERTY(qreal fps READ fps NOTIFY factsChanged)
    Q_PROPERTY(QString decoderUsed READ decoderUsed NOTIFY factsChanged)
    // At most 4 changes a second while playing, at once on a seek or a
    // state change.
    Q_PROPERTY(int positionMs READ positionMs NOTIFY positionChanged)
    Q_PROPERTY(bool ended READ ended NOTIFY endedChanged)
    // From `source` set to its first frame on screen.
    Q_PROPERTY(int startMs READ startMs NOTIFY startMsChanged)
    // Dev number, sampled once a second while playing with sound.
    Q_PROPERTY(int audioUnderruns READ audioUnderruns NOTIFY devChanged)
    // Whether the sandboxed player can run at all (its binary and bwrap).
    Q_PROPERTY(bool available READ available CONSTANT)

public:
    explicit ViewVideo(QQuickItem *parent = nullptr);
    ~ViewVideo() override;

    QString source() const { return m_source; }
    void setSource(const QString &source);
    bool playing() const { return m_playing; }
    void setPlaying(bool playing);
    qreal volume() const { return m_volume; }
    void setVolume(qreal volume);
    bool muted() const { return m_muted; }
    void setMuted(bool muted);
    bool loop() const { return m_loop; }
    void setLoop(bool loop);
    qreal speed() const { return m_speed; }
    void setSpeed(qreal speed);
    qreal uiScale() const { return m_uiScale; }
    void setUiScale(qreal scale);
    QString status() const { return m_status; }
    QString error() const { return m_error; }
    QString limit() const { return m_limit; }
    int videoWidth() const { return m_videoSize.width(); }
    int videoHeight() const { return m_videoSize.height(); }
    int durationMs() const { return int(m_durationUs / 1000); }
    bool hasAudio() const { return m_hasAudio; }
    QString codec() const { return m_codec; }
    qreal fps() const { return m_fps; }
    QString decoderUsed() const { return m_decoderUsed; }
    int positionMs() const { return int(m_posUs / 1000); }
    bool ended() const { return m_ended; }
    int startMs() const { return m_startMs; }
    int audioUnderruns() const { return m_sink.underruns(); }
    bool available() const;

    Q_INVOKABLE void seek(int ms);

    // For ViewProgress (C++): the position at `nowNs` (WindowClock::now),
    // moving on from the last Position while it plays.
    qint64 positionUsAt(qint64 nowNs) const;
    qint64 durationUs() const { return m_durationUs; }
    bool advancing() const;

signals:
    void sourceChanged();
    void playingChanged();
    void volumeChanged();
    void mutedChanged();
    void loopChanged();
    void speedChanged();
    void uiScaleChanged();
    void statusChanged();
    void factsChanged();
    void positionChanged();
    void endedChanged();
    void startMsChanged();
    void devChanged();
    // The position's base moved (a Position, a seek, play or pause).
    void clockChanged();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void geometryChange(const QRectF &now, const QRectF &before) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void refresh();
    void start();
    void onFile(const VideoFile &file);
    void stopAll();
    void closePcm();
    void onReady(const wallproto::Packet &p);
    void onPosition(quint32 state, qint64 timeUs);
    void sample();
    void applyVolume();
    void fail(const QString &error, const QString &limit = {});
    void setStatus(const QString &status);
    void setPosition(qint64 us, quint32 state);
    QSize pixels() const;
    void watchScale();

    QString m_source, m_status, m_error, m_limit, m_codec, m_decoderUsed;
    bool m_playing = false, m_muted = false, m_loop = false, m_hasAudio = false, m_ended = false, m_picture = false;
    qreal m_volume = 1, m_speed = 1, m_fps = 0, m_uiScale = 0;
    QSize m_videoSize;
    qint64 m_durationUs = 0;
    // The last Position: its time, when it came (WindowClock::now), its state.
    qint64 m_posUs = 0, m_posAtNs = 0;
    quint32 m_state = wallproto::StatePaused;
    // The frame on screen's time.
    qint64 m_frameUs = 0;
    int m_startMs = 0;
    // The pipe's read end until Ready says whether there is sound.
    int m_pcmFd = -1;
    // The source's open on a worker: pending, and its generation (a later
    // one, or a stop, drops a late answer).
    bool m_opening = false;
    quint64 m_openGeneration = 0;
    QElapsedTimer m_since;
    FrameFeed m_feed;
    WatchLink m_link;
    PcmSink m_sink;
    SyncProbe m_probe;
    QTimer m_settle;
    QTimer m_sampler;
    // How long after a start the box is watched: longer than any reveal.
    static constexpr int kScaleWatchMs = 1000;
    QMetaObject::Connection m_scaleWatch;
    QTimer m_scaleWatchEnd;
    QSize m_watched;
};
