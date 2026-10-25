// ProgressEdge: an empty item as wide as the played part of its parent, set in C++ from the clock, for a bar's fill and knob to anchor to.
#pragma once

#include "playbackclock.h"

#include <QtCore/qpointer.h>
#include <QtQuick/qquickitem.h>

// Its width is max(minimum, parent width * clock.fraction), rounded with
// `rounded` (Math.round), kept while `active` is false. A fill anchors its
// right edge to it, a knob its left edge (with the knob's offset as the
// margin): the bar moves with no binding evaluated per frame.
class ProgressEdge : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(PlaybackClock *clock READ clock WRITE setClock NOTIFY clockChanged)
    Q_PROPERTY(bool active READ active WRITE setActive NOTIFY activeChanged)
    Q_PROPERTY(qreal minimum READ minimum WRITE setMinimum NOTIFY minimumChanged)
    Q_PROPERTY(bool rounded READ rounded WRITE setRounded NOTIFY roundedChanged)

public:
    explicit ProgressEdge(QQuickItem *parent = nullptr) : QQuickItem(parent) {}

    PlaybackClock *clock() const { return m_clock; }
    bool active() const { return m_active; }
    qreal minimum() const { return m_minimum; }
    bool rounded() const { return m_rounded; }
    void setClock(PlaybackClock *clock);
    void setActive(bool active);
    void setMinimum(qreal minimum);
    void setRounded(bool rounded);

signals:
    void clockChanged();
    void activeChanged();
    void minimumChanged();
    void roundedChanged();

protected:
    void componentComplete() override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private:
    void refresh();

    QPointer<PlaybackClock> m_clock;
    QPointer<QQuickItem> m_span;
    QMetaObject::Connection m_moved;
    QMetaObject::Connection m_spanWidth;
    qreal m_minimum = 0;
    bool m_active = true;
    bool m_rounded = false;
};
