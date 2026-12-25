// InkSelect: the pointer turned into a rectangle (drawn, a window taken, moved or resized by its handles), and its look handed to SelectPaint.
#include "inkselect.h"

#include "selectpaint.h"

#include <QtCore/qline.h>
#include <QtGui/qcursor.h>
#include <QtGui/qevent.h>

#include <algorithm>
#include <cmath>

namespace {
// A press that moves less than this is a click.
constexpr qreal clickSlop = 4;
// How far from a handle's centre it still takes the pointer.
constexpr qreal handleReach = 10;
// The smallest rectangle a drag leaves.
constexpr qreal minSide = 4;

QRectF clampInto(QRectF r, const QRectF &limits)
{
    r.setWidth(std::min(r.width(), limits.width()));
    r.setHeight(std::min(r.height(), limits.height()));
    r.moveLeft(std::clamp(r.left(), limits.left(), limits.right() - r.width()));
    r.moveTop(std::clamp(r.top(), limits.top(), limits.bottom() - r.height()));
    return r;
}

// r shrunk to `ratio` about its centre.
QRectF atRatio(const QRectF &r, qreal ratio)
{
    if (ratio <= 0 || r.isEmpty())
        return r;
    QRectF out = r;
    if (r.width() / r.height() > ratio)
        out.setWidth(r.height() * ratio);
    else
        out.setHeight(r.width() / ratio);
    out.moveCenter(r.center());
    return out;
}
} // namespace

InkSelect::InkSelect(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents, true);
}

void InkSelect::setMode(const QString &mode)
{
    if (mode == m_mode)
        return;
    m_mode = mode;
    setDrag(Drag::None);
    setAcceptedMouseButtons(mode.isEmpty() ? Qt::NoButton : Qt::LeftButton);
    setAcceptHoverEvents(!mode.isEmpty());
    // Off, it holds no cursor at all: a cursor set here would be the
    // layer's over the canvas's crosshair and I-beam (Qt picks the
    // topmost item with one).
    if (mode.isEmpty())
        unsetCursor();
    else
        setCursor(Qt::CrossCursor);
    setLit(mode == QLatin1String("adjust") ? m_rect : QRectF());
    emit modeChanged();
    update();
}

void InkSelect::setRect(const QRectF &rect)
{
    if (rect == m_rect)
        return;
    m_rect = rect;
    if (m_mode == QLatin1String("adjust") || m_drag == Drag::New)
        setLit(rect);
    emit rectChanged();
    update();
}

void InkSelect::setBounds(const QRectF &bounds)
{
    if (bounds == m_bounds)
        return;
    m_bounds = bounds;
    emit boundsChanged();
}

void InkSelect::setWindows(const QVariantList &windows)
{
    m_windowList = windows;
    m_windows.clear();
    for (const QVariant &w : windows)
        m_windows.push_back(w.toRectF());
    emit windowsChanged();
}

// The rectangle keeps its centre and shrinks to the new ratio.
void InkSelect::setRatio(qreal ratio)
{
    if (ratio == m_ratio)
        return;
    m_ratio = ratio;
    if (!m_rect.isEmpty())
        setRect(clampInto(atRatio(m_rect, ratio), limits()));
    emit ratioChanged();
    if (m_mode == QLatin1String("adjust"))
        emit adjusted();
}

QRectF InkSelect::limits() const
{
    return m_bounds.isEmpty() ? QRectF(0, 0, width(), height()) : m_bounds;
}

QRectF InkSelect::windowAt(QPointF p) const
{
    for (const QRectF &w : m_windows)
        if (w.contains(p))
            return w.intersected(limits());
    return {};
}

int InkSelect::handleAt(QPointF p) const
{
    const QRectF r = m_rect;
    const bool left = std::abs(p.x() - r.left()) <= handleReach;
    const bool right = std::abs(p.x() - r.right()) <= handleReach;
    const bool top = std::abs(p.y() - r.top()) <= handleReach;
    const bool bottom = std::abs(p.y() - r.bottom()) <= handleReach;
    const bool midX = std::abs(p.x() - r.center().x()) <= handleReach;
    const bool midY = std::abs(p.y() - r.center().y()) <= handleReach;
    const int h = (left ? 1 : right ? 2 : 0) | (top ? 4 : bottom ? 8 : 0);
    // Corners anywhere; an edge's handle only at its middle.
    if ((h & 3) && (h & 12))
        return h;
    if ((h & 3) && midY)
        return h;
    if ((h & 12) && midX)
        return h;
    return 0;
}

void InkSelect::mousePressEvent(QMouseEvent *event)
{
    if (m_mode.isEmpty() || event->button() != Qt::LeftButton) {
        event->ignore();
        return;
    }
    const QPointF p = event->position();
    m_anchor = p;
    m_start = m_rect;
    m_before = m_rect;
    m_moved = false;
    if (m_mode == QLatin1String("adjust") && !m_rect.isEmpty()) {
        m_edges = handleAt(p);
        if (m_edges) {
            setDrag(Drag::Resize);
            return;
        }
        if (m_rect.contains(p)) {
            setDrag(Drag::Move);
            return;
        }
    }
    setDrag(Drag::New);
}

void InkSelect::mouseMoveEvent(QMouseEvent *event)
{
    const QPointF p = event->position();
    if (!m_moved && QLineF(p, m_anchor).length() < clickSlop)
        return;
    m_moved = true;
    switch (m_drag) {
    case Drag::None:
        return;
    case Drag::Move:
        setRect(clampInto(m_start.translated(p - m_anchor), limits()));
        return;
    case Drag::Resize:
        resizeTo(p);
        return;
    case Drag::New: {
        if (m_mode == QLatin1String("window"))
            return;
        // A drag begun outside the bounds (the margin around an image)
        // starts at their edge.
        const QRectF lim = limits();
        const QPointF a(std::clamp(m_anchor.x(), lim.left(), lim.right()),
                        std::clamp(m_anchor.y(), lim.top(), lim.bottom()));
        m_start = QRectF(a, QSizeF(0, 0));
        m_edges = (p.x() < a.x() ? 1 : 2) | (p.y() < a.y() ? 4 : 8);
        resizeTo(p);
        return;
    }
    }
}

// The edges in `m_edges` follow p, the opposite ones stay; with a ratio
// the other side follows, keeping the dragged corner's opposite (or the
// edge's middle) still.
void InkSelect::resizeTo(QPointF p)
{
    const QRectF lim = limits();
    p = QPointF(std::clamp(p.x(), lim.left(), lim.right()), std::clamp(p.y(), lim.top(), lim.bottom()));
    QRectF r = m_start;
    if (m_edges & 1)
        r.setLeft(p.x());
    if (m_edges & 2)
        r.setRight(p.x());
    if (m_edges & 4)
        r.setTop(p.y());
    if (m_edges & 8)
        r.setBottom(p.y());
    setRect(fitted(r.normalized(), m_edges));
}

QRectF InkSelect::fitted(QRectF r, int edges) const
{
    if (m_ratio <= 0 || r.isEmpty())
        return r;
    const QRectF lim = limits();
    const bool horizontal = edges & 3;
    const bool vertical = edges & 12;
    QSizeF s = r.size();
    if (horizontal && (!vertical || s.width() / s.height() < m_ratio))
        s.setHeight(s.width() / m_ratio);
    else
        s.setWidth(s.height() * m_ratio);
    QRectF out(r.topLeft(), s);
    if (edges & 1)
        out.moveRight(r.right());
    if (edges & 4)
        out.moveBottom(r.bottom());
    if (!vertical)
        out.moveTop(r.center().y() - s.height() / 2);
    if (!horizontal)
        out.moveLeft(r.center().x() - s.width() / 2);
    // Past the bounds, the whole rectangle shrinks to fit at its ratio.
    const QRectF in = out.intersected(lim);
    if (in != out && !in.isEmpty()) {
        const qreal k = std::min(in.width() / out.width(), in.height() / out.height());
        out.setSize(out.size() * k);
        out = clampInto(out, lim);
    }
    return out;
}

void InkSelect::mouseReleaseEvent(QMouseEvent *event)
{
    const Drag drag = m_drag;
    setDrag(Drag::None);
    const QRectF r(std::round(m_rect.x()), std::round(m_rect.y()), std::round(m_rect.width()),
                   std::round(m_rect.height()));
    if (m_mode == QLatin1String("adjust")) {
        if (drag == Drag::New && (r.width() < minSide || r.height() < minSide || !m_moved)) {
            const QRectF w = windowAt(event->position());
            setRect(w.isEmpty() ? m_before : clampInto(atRatio(w, m_ratio), limits()));
        } else {
            setRect(r);
        }
        emit adjusted();
        return;
    }
    if (drag == Drag::New && m_moved && m_mode == QLatin1String("pick") && r.width() >= minSide
        && r.height() >= minSide) {
        setRect(r);
        emit picked(r, false);
        return;
    }
    // A click in "pick" takes the whole screen (the bounds); windows are
    // the "window" mode's.
    if (m_mode == QLatin1String("pick")) {
        if (drag == Drag::New)
            emit picked(limits(), false);
        return;
    }
    const QRectF w = windowAt(event->position());
    if (!w.isEmpty())
        emit picked(w, true);
    pointCursor(event->position());
}

void InkSelect::mouseUngrabEvent()
{
    setDrag(Drag::None);
}

void InkSelect::hoverMoveEvent(QHoverEvent *event)
{
    pointCursor(event->position());
}

void InkSelect::hoverLeaveEvent(QHoverEvent *)
{
    if (m_mode != QLatin1String("adjust") && m_drag == Drag::None)
        setLit(QRectF());
}

// The lit window and the cursor for where the pointer rests.
void InkSelect::pointCursor(QPointF p)
{
    if (m_mode == QLatin1String("adjust")) {
        const int h = handleAt(p);
        const bool diag = (h & 3) && (h & 12);
        const bool falling = h == 5 || h == 10;
        setCursor(diag                 ? (falling ? Qt::SizeFDiagCursor : Qt::SizeBDiagCursor)
                  : (h & 3)            ? Qt::SizeHorCursor
                  : (h & 12)           ? Qt::SizeVerCursor
                  : m_rect.contains(p) ? Qt::SizeAllCursor
                                       : Qt::CrossCursor);
        return;
    }
    if (m_drag == Drag::None && m_mode == QLatin1String("window"))
        setLit(windowAt(p));
}

void InkSelect::setLit(const QRectF &lit)
{
    if (lit == m_lit)
        return;
    m_lit = lit;
    update();
}

void InkSelect::setDrag(Drag drag)
{
    if (drag == m_drag)
        return;
    const bool was = dragging();
    m_drag = drag;
    if (was != dragging())
        emit draggingChanged();
    update();
}

QSGNode *InkSelect::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    const bool adjusting = m_mode == QLatin1String("adjust");
    const bool drawing = m_drag == Drag::New && m_moved && m_mode == QLatin1String("pick");
    SelectLook look;
    look.shown = !m_mode.isEmpty();
    look.size = size();
    look.lit = adjusting || drawing ? m_rect : m_lit;
    look.window = !adjusting && !drawing;
    look.handles = adjusting;
    look.thirds = adjusting && m_drag != Drag::None;
    look.dim = m_dim;
    look.line = m_line;
    look.accent = m_accent;
    return SelectPaint::update(old, window(), look);
}
