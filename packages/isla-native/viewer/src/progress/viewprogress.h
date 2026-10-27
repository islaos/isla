// ViewProgress: an empty item whose x is a ViewVideo's play position along a seek bar, moved in C++ on its own window's frames while the video plays.
#pragma once

#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include "viewvideo.h"
#include "windowclock.h"

// The bar's fill anchors its right edge to this item's horizontal centre
// and the knob follows it too, so the bar moves with no binding per frame
// (as Isla.Playback's ProgressEdge). While the video advances, x moves
// each frame of this window when a device pixel takes under 25 ms, else
// it wakes once per device pixel; paused or ended, nothing runs.
class ViewProgress : public QQuickItem, public FrameClient
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(ViewVideo *video READ video WRITE setVideo NOTIFY videoChanged)
    Q_PROPERTY(QQuickItem *track READ track WRITE setTrack NOTIFY trackChanged)

public:
    explicit ViewProgress(QQuickItem *parent = nullptr);
    ~ViewProgress() override;

    ViewVideo *video() const { return m_video; }
    void setVideo(ViewVideo *video);
    QQuickItem *track() const { return m_track; }
    void setTrack(QQuickItem *track);

    void frame(qint64 nowNs) override;

signals:
    void videoChanged();
    void trackChanged();

protected:
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void refresh();
    void stopClock();

    QPointer<ViewVideo> m_video;
    QPointer<QQuickItem> m_track;
    QPointer<WindowClock> m_clock;
    QMetaObject::Connection m_clockMoved, m_trackWidth;
    bool m_perFrame = false;
};
