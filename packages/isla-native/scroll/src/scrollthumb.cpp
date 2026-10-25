// ScrollThumb: following the source's offset, its parent's height and its own, and setting its y.
#include "scrollthumb.h"

#include "follow.h"

#include <algorithm>
#include <cmath>

void ScrollThumb::componentComplete()
{
    QQuickItem::componentComplete();
    place();
}

void ScrollThumb::setSource(QObject *source)
{
    if (m_source == source)
        return;
    m_source = source;
    attach();
    emit sourceChanged();
}

void ScrollThumb::setSourceProperty(const QString &name)
{
    if (m_sourceProperty == name)
        return;
    m_sourceProperty = name;
    attach();
    emit sourcePropertyChanged();
}

void ScrollThumb::setRange(qreal range)
{
    if (m_range == range)
        return;
    m_range = range;
    emit rangeChanged();
    place();
}

void ScrollThumb::setTrack(qreal track)
{
    if (m_track == track)
        return;
    m_track = track;
    emit trackChanged();
    place();
}

void ScrollThumb::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry)
{
    QQuickItem::geometryChange(newGeometry, oldGeometry);
    if (newGeometry.height() != oldGeometry.height())
        place();
}

// The parent's height is the track when `track` is 0, followed in C++.
void ScrollThumb::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change != ItemParentHasChanged)
        return;
    disconnect(m_spanHeight);
    m_span = data.item;
    if (m_span)
        m_spanHeight = connect(m_span, &QQuickItem::heightChanged, this, [this] {
            if (m_track <= 0)
                place();
        });
    place();
}

void ScrollThumb::attach()
{
    disconnect(m_moved);
    disconnect(m_destroyed);
    m_property = follow::property(m_source, m_sourceProperty);
    m_moved = follow::connect(m_source, m_property, this, "place()");
    if (m_source)
        m_destroyed = connect(m_source, &QObject::destroyed, this, &ScrollThumb::sourceDestroyed);
    place();
}

// The connections died with the source; the thumb stays where it is.
void ScrollThumb::sourceDestroyed()
{
    m_property = QMetaProperty();
    m_moved = {};
    m_destroyed = {};
    emit sourceChanged();
}

void ScrollThumb::place()
{
    if (m_source && m_property.isValid())
        m_position = follow::read(m_source, m_property);
    const qreal fraction = m_range > 0 ? std::clamp(m_position / m_range, qreal(0), qreal(1)) : 0;
    if (m_fraction != fraction) {
        m_fraction = fraction;
        emit fractionChanged();
    }
    if (!isComponentComplete())
        return;
    const qreal track = m_track > 0 ? m_track : (m_span ? m_span->height() : 0);
    setY(std::round(fraction * (track - height())));
}
