// ViewPort's input: the wheel zooms at the pointer, a left drag pans with the closed hand, a double click toggles fit and 100%, a touchpad pinch zooms.
#include "viewport.h"

#include <QtGui/qcursor.h>
#include <QtGui/qevent.h>

#include <cmath>

// A mouse wheel's notches step (snapping through fit and 100%) and glide;
// a touchpad's smooth scroll follows at once.
void ViewPort::wheelEvent(QWheelEvent *event)
{
    const int dy = event->angleDelta().y();
    if (dy == 0 || m_cw <= 0) {
        event->ignore();
        return;
    }
    const bool notches = event->pixelDelta().isNull() && dy % 120 == 0;
    double zoom = m_tZoom;
    if (notches) {
        for (int n = 0; n < std::abs(dy / 120); n++)
            zoom = PortMath::stepZoom(zoom, dy > 0, m_fit, m_maxZoom);
    } else {
        zoom *= std::pow(1.25, dy / 120.0);
    }
    zoomAtPoint(zoom, event->position(), !notches);
    event->accept();
}

// Every left press is taken (a double click needs its press); only a
// zoomed picture drags.
void ViewPort::mousePressEvent(QMouseEvent *event)
{
    event->accept();
    if (!zoomed())
        return;
    m_dragging = true;
    m_dragFrom = event->position();
    setCursor(Qt::ClosedHandCursor);
}

void ViewPort::mouseMoveEvent(QMouseEvent *event)
{
    if (!m_dragging)
        return;
    const QPointF delta = event->position() - m_dragFrom;
    m_dragFrom = event->position();
    const double k = scale() / m_tZoom;
    aim(m_tZoom, PortMath::Center{m_tc.x - delta.x() * k, m_tc.y - delta.y() * k}, true);
    event->accept();
}

void ViewPort::mouseReleaseEvent(QMouseEvent *event)
{
    mouseUngrabEvent();
    event->accept();
}

void ViewPort::mouseUngrabEvent()
{
    if (!m_dragging)
        return;
    m_dragging = false;
    unsetCursor();
}

void ViewPort::mouseDoubleClickEvent(QMouseEvent *event)
{
    if (fitted())
        zoomAtPoint(1, event->position(), false);
    else
        fit();
    event->accept();
}

bool ViewPort::event(QEvent *event)
{
    if (event->type() != QEvent::NativeGesture)
        return QQuickItem::event(event);
    auto *gesture = static_cast<QNativeGestureEvent *>(event);
    if (gesture->gestureType() == Qt::ZoomNativeGesture && m_cw > 0)
        zoomAtPoint(m_tZoom * (1 + gesture->value()), gesture->position(), true);
    event->accept();
    return true;
}
