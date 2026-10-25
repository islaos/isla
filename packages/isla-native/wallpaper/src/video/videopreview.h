// VideoPreview: a picker tile's hover preview, the video's first 2 s at 320x180 that the sandboxed player decodes once on the processor and then loops from memory.
#pragma once

#include <QtCore/qmutex.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include <memory>
#include <optional>

#include "bufferset.h"
#include "intake.h"
#include "playerprocess.h"

// While `active` a player runs in Preview mode (no GPU node in its
// sandbox): its frames land in a memfd's slots, each Frame names the slot
// to show, uploaded into one texture (320x180, 230 KB). Inactive, the
// player ends at once and the last frame stays for the tile's fade out
// (200 ms), then the picture and its memory go; `showing` is true from the
// first frame on screen until then.
class VideoPreview : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(bool showing READ showing NOTIFY showingChanged)

public:
    explicit VideoPreview(QQuickItem *parent = nullptr);
    ~VideoPreview() override;

    QString source() const { return m_source; }
    void setSource(const QString &source);
    bool active() const { return m_active; }
    void setActive(bool active);
    bool showing() const { return m_showing; }

signals:
    void sourceChanged();
    void activeChanged();
    void showingChanged();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;

private:
    void refresh();
    void onPacket(const wallproto::Packet &p, FdList &fds);
    void stop();
    void clear();
    void setShowing(bool showing);

    QString m_source;
    bool m_active = false, m_showing = false;
    PlayerPtr m_player;
    std::optional<wallproto::SoftIntake> m_intake;
    QTimer m_fadeOut;

    // Handed to the render thread under m_lock.
    QMutex m_lock;
    struct NewSet
    {
        Layout layout;
        FdList fds;
    };
    std::optional<NewSet> m_set;
    std::optional<quint32> m_frame;
    bool m_clear = false;
};
