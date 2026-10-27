// deviceScale: the device pixels one unit of an item covers, its scene's scale (the island's Theme.ui) and the window's pixel ratio together.
#pragma once

#include <QtQuick/qquickitem.h>
#include <QtQuick/qquickwindow.h>

#include <cmath>

inline qreal deviceScale(const QQuickItem *item)
{
    const QPointF a = item->mapToScene(QPointF(0, 0));
    const QPointF b = item->mapToScene(QPointF(1, 0));
    const qreal scene = std::hypot(b.x() - a.x(), b.y() - a.y());
    const qreal dpr = item->window() ? item->window()->effectiveDevicePixelRatio() : 1;
    return (scene > 0 ? scene : 1) * dpr;
}
