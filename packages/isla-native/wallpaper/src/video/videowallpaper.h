// VideoWallpaper: a video file as one output's wallpaper, decoded by the sandboxed isla-wallpaper-player and shown from its dmabufs; a pause ends the player and keeps the last frame.
#pragma once

#include <QtCore/qmutex.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include <memory>
#include <optional>

#include "fencewait.h"
#include "intake.h"
#include "playerprocess.h"
#include "videonode.h"

// The player runs only while it has something to show: until the first
// frame of a new source (a preroll, held still, which is the poster), and
// while `playing` with the window exposed and nothing `hold`ing it. A
// pause stops the player at once (its GPU context, its VRAM, its decoder)
// and the frame on screen stays; playing again starts a new player at the
// time it stopped, prerolled, so the picture continues. A player that ends
// without being asked to restarts after 1, 4 and 15 s, then the item gives
// up ("crashed"). An Error from the player is final for that source.
// Frames come at the video's own rate (at most about 30 with `cap30`),
// imported on the render thread, never through script.
class VideoWallpaper : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(bool playing READ playing WRITE setPlaying NOTIFY playingChanged)
    // Holds the start of playback (the poster is being grabbed).
    Q_PROPERTY(bool hold READ hold WRITE setHold NOTIFY holdChanged)
    // "auto", "gpu" or "cpu".
    Q_PROPERTY(QString decoder READ decoder WRITE setDecoder NOTIFY decoderChanged)
    Q_PROPERTY(bool cap30 READ cap30 WRITE setCap30 NOTIFY cap30Changed)
    // "idle", "loading", "playing", "paused" or "error".
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    // "missing", "not-video", "too-large", "unsupported", "decode-failed",
    // "gpu-unavailable", "crashed", "unavailable" (no player), or "".
    Q_PROPERTY(QString error READ error NOTIFY statusChanged)
    // For "too-large": "size", "resolution", "rate" or "duration".
    Q_PROPERTY(QString limit READ limit NOTIFY statusChanged)
    // The rate frames are shown at, and what decodes them ("gpu", "cpu").
    Q_PROPERTY(qreal fps READ fps NOTIFY factsChanged)
    Q_PROPERTY(QString decoderUsed READ decoderUsed NOTIFY factsChanged)
    // False while the player runs without the systemd scope's caps.
    Q_PROPERTY(bool limited READ limited NOTIFY factsChanged)
    // Names the poster's picture: the file as it is and the size.
    Q_PROPERTY(QString posterKey READ posterKey NOTIFY posterKeyChanged)
    // The output's size in device pixels: the frames', and the poster's.
    Q_PROPERTY(QSize pixelSize READ pixels NOTIFY posterKeyChanged)
    Q_PROPERTY(bool hasFrame READ hasFrame NOTIFY hasFrameChanged)

public:
    explicit VideoWallpaper(QQuickItem *parent = nullptr);
    ~VideoWallpaper() override;

    QString source() const { return m_source; }
    void setSource(const QString &source);
    bool playing() const { return m_playing; }
    void setPlaying(bool playing);
    bool hold() const { return m_hold; }
    void setHold(bool hold);
    QString decoder() const { return m_decoder; }
    void setDecoder(const QString &decoder);
    bool cap30() const { return m_cap30; }
    void setCap30(bool cap);
    QString status() const { return m_status; }
    QString error() const { return m_error; }
    QString limit() const { return m_limit; }
    qreal fps() const { return m_fps; }
    QString decoderUsed() const { return m_decoderUsed; }
    bool limited() const { return m_limited; }
    QString posterKey() const;
    bool hasFrame() const { return m_hasFrame; }

signals:
    void sourceChanged();
    void playingChanged();
    void holdChanged();
    void decoderChanged();
    void cap30Changed();
    void statusChanged();
    void factsChanged();
    void posterKeyChanged();
    void hasFrameChanged();
    // The first frame of this source is on screen (the poster's moment;
    // a grab now draws it).
    void firstFrame();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void geometryChange(const QRectF &now, const QRectF &before) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void refresh();
    void start();
    void stopPlayer(bool trim);
    void onPacket(const wallproto::Packet &p, FdList &fds);
    void onBuffers(const wallproto::Packet &p, FdList &fds);
    void onFrame(const wallproto::Packet &p, FdList &fds);
    void deliver(quint32 index, qint64 timeUs);
    void release(quint32 index);
    void breach(const char *why);
    void onEnd(bool malformed);
    void onReport(const RenderReport &r);
    void fail(const QString &error, const QString &limit = {});
    void setStatus(const QString &status);
    QSize pixels() const;

    QString m_source, m_decoder = QStringLiteral("auto"), m_status = QStringLiteral("idle"), m_error, m_limit,
                      m_decoderUsed;
    QString m_identity;
    bool m_limited = true;
    bool m_playing = false, m_hold = false, m_cap30 = false, m_exposed = false, m_hasFrame = false;
    qreal m_fps = 0;
    int m_minor = 0;
    PlayerPtr m_player;
    bool m_prerolled = false, m_sentPlay = false, m_fellBack = false;
    QSize m_playerSize;
    quint64 m_gen = 0;
    // Bumped by each new source, so a late report of the old one is dropped.
    quint64 m_epoch = 0;
    quint64 m_lastBuffers = 0;
    qint64 m_resumeUs = 0;
    int m_restarts = 0;
    QTimer m_backoff;
    QTimer m_firstFrame;
    // What this player may send next (PlayIntake), from its Open on.
    std::optional<wallproto::PlayIntake> m_intake;
    // The newest frame until its fences signal, and copies of the dmabufs
    // for their implicit fences.
    std::unique_ptr<FenceWait> m_wait;
    quint32 m_waitIndex = 0;
    FdList m_dmabufs;
    QPointer<QQuickWindow> m_window;

    QMutex m_lock;
    Handoff m_handoff;
};
