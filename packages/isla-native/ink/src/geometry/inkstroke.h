// InkStroke: one annotation (a pen or highlighter stroke, an arrow, a box, a pixelated area or a text), its smoothed path, the polylines it draws and its hit test.
#pragma once

#include <QtCore/qpoint.h>
#include <QtCore/qrect.h>
#include <QtCore/qstring.h>
#include <QtGui/qcolor.h>
#include <QtGui/qfont.h>

#include <vector>

// Pixel is a pixelated area: the canvas draws nothing for it, the layer
// draws the backdrop under it in coarse blocks (InkCanvas::pixels).
enum class InkKind { Pen, Marker, Arrow, Box, Pixel, Text };

// Pen and highlighter strokes keep the pointer's points and a centripetal
// Catmull-Rom spline through them, subdivided about every 2.5 px. A
// segment's spline needs the points on both sides of it, so all but the
// last segments are final and cached (`m_smooth`); only the tail is
// computed again as a point arrives. Arrows, boxes and pixelated areas
// keep their two corners, a text its first line's top left.
class InkStroke
{
public:
    InkStroke(InkKind kind, const QColor &color, float width, QPointF at);
    InkStroke(const QString &text, const QFont &font, const QColor &color, QPointF at);

    InkKind kind() const { return m_kind; }
    const QColor &color() const { return m_color; }
    float width() const { return m_width; }
    const QString &text() const { return m_text; }
    const QFont &font() const { return m_font; }
    QPointF at() const { return m_input.front(); }
    // Set once by the canvas: what its scene graph node knows the stroke by.
    quint64 id() const { return m_id; }
    void setId(quint64 id) { m_id = id; }
    bool finished() const { return m_finished; }
    // A pen or highlighter path in two parts: the spline points that never
    // change again (`settled`, from the start), then the ones the next
    // pointer point may still move (`tail`, a segment or two).
    const std::vector<QPointF> &settled() const { return m_smooth; }
    std::vector<QPointF> tail() const;

    // A pointer position while drawing: true when the stroke changed.
    bool append(QPointF p);
    // The pointer let go: the whole spline becomes final.
    void finish();
    // An arrow or box with no size, nothing to keep.
    bool empty() const;
    // What is drawn: the polylines, closed for a box, with round caps for
    // the rest.
    std::vector<std::vector<QPointF>> lines() const;
    bool closed() const { return m_kind == InkKind::Box; }
    bool hits(QPointF p, float tolerance) const;
    QRectF textBounds() const;
    // A box or a pixelated area, from its two corners.
    QRectF area() const;

private:
    void smoothSegment(size_t j, std::vector<QPointF> &out) const;
    std::vector<QPointF> path() const;

    InkKind m_kind;
    QColor m_color;
    float m_width;
    std::vector<QPointF> m_input;
    std::vector<QPointF> m_smooth;
    size_t m_final = 0;
    quint64 m_id = 0;
    bool m_finished = false;
    QString m_text;
    QFont m_font;
};
