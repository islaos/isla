// VideoCheck: whether the picker can offer a video, and its thumbnail: the sandboxed player probes it and draws its first frame once, cached by the file's identity.
#pragma once

#include <QtCore/qobject.h>
#include <QtCore/qpointer.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>

#include <optional>

#include "intake.h"
#include "playerprocess.h"

// The cache is $XDG_CACHE_HOME/isla/wallpaper/videos/<sha256>.json (the
// facts, or the error) and .png (the thumbnail, 400x225, encoded by Isla
// from the player's pixels), keyed by the path and the file's identity, so
// an edited file is checked again. Checks run one at a time for the whole
// process, in the order asked; one that takes over 20 s is killed and not
// cached.
class VideoCheck : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    // "", "checking", "ready" or "failed".
    Q_PROPERTY(QString status READ status NOTIFY changed)
    // As VideoWallpaper's errors, and its too-large limits.
    Q_PROPERTY(QString error READ error NOTIFY changed)
    Q_PROPERTY(QString limit READ limit NOTIFY changed)
    Q_PROPERTY(QString thumb READ thumb NOTIFY changed)
    Q_PROPERTY(int videoWidth READ videoWidth NOTIFY changed)
    Q_PROPERTY(int videoHeight READ videoHeight NOTIFY changed)
    Q_PROPERTY(qreal fps READ fps NOTIFY changed)
    // Whether the player and bubblewrap are there at all.
    Q_PROPERTY(bool available READ available CONSTANT)

public:
    explicit VideoCheck(QObject *parent = nullptr);
    ~VideoCheck() override;

    QString source() const { return m_source; }
    void setSource(const QString &source);
    QString status() const { return m_status; }
    QString error() const { return m_error; }
    QString limit() const { return m_limit; }
    QString thumb() const { return m_thumb; }
    int videoWidth() const { return m_width; }
    int videoHeight() const { return m_height; }
    qreal fps() const { return m_fps; }
    bool available() const;

signals:
    void sourceChanged();
    void changed();

private:
    void begin();
    void run();
    void onPacket(const wallproto::Packet &p, FdList &fds);
    void finish(const QString &status, const QString &error, const QString &limit, bool cache);
    void thumbnail();
    void store(const QImage &image);
    bool loadCached();
    static void next();

    QString m_source, m_status, m_error, m_limit, m_thumb, m_key;
    int m_width = 0, m_height = 0;
    qreal m_fps = 0;
    qint64 m_durationUs = 0;
    PlayerPtr m_player;
    std::optional<wallproto::SoftIntake> m_intake;
    QTimer m_timeout;
    quint32 m_stride = 0;
    int m_memfd = -1;
};
