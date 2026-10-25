// ProgressEdge: following the clock's moved() and its parent's width, and setting its own width.
#include "progressedge.h"

#include "jstext.h"

#include <algorithm>

void ProgressEdge::componentComplete()
{
    QQuickItem::componentComplete();
    refresh();
}

void ProgressEdge::setClock(PlaybackClock *clock)
{
    if (m_clock == clock)
        return;
    disconnect(m_moved);
    m_clock = clock;
    if (m_clock)
        m_moved = connect(m_clock, &PlaybackClock::moved, this, &ProgressEdge::refresh);
    emit clockChanged();
    refresh();
}

void ProgressEdge::setActive(bool active)
{
    if (m_active == active)
        return;
    m_active = active;
    emit activeChanged();
    refresh();
}

void ProgressEdge::setMinimum(qreal minimum)
{
    if (m_minimum == minimum)
        return;
    m_minimum = minimum;
    emit minimumChanged();
    refresh();
}

void ProgressEdge::setRounded(bool rounded)
{
    if (m_rounded == rounded)
        return;
    m_rounded = rounded;
    emit roundedChanged();
    refresh();
}

// The span is the parent's width, followed in C++.
void ProgressEdge::itemChange(ItemChange change, const ItemChangeData &data)
{
    QQuickItem::itemChange(change, data);
    if (change != ItemParentHasChanged)
        return;
    disconnect(m_spanWidth);
    m_span = data.item;
    if (m_span)
        m_spanWidth = connect(m_span, &QQuickItem::widthChanged, this, &ProgressEdge::refresh);
    refresh();
}

void ProgressEdge::refresh()
{
    if (!isComponentComplete() || !m_active || !m_clock || !m_span)
        return;
    const double played = m_span->width() * m_clock->fraction();
    setWidth(std::max(double(m_minimum), m_rounded ? jstext::round(played) : played));
}
