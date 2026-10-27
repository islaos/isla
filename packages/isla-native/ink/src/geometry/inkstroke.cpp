// InkStroke: the spline through a stroke's points, the arrow's head, the box's corners and the distance tests of the eraser.
#include "inkstroke.h"

#include <QtGui/qfontmetrics.h>

#include <algorithm>
#include <cmath>

namespace {
// Pointer points closer than this to the last one add nothing.
constexpr qreal minStep = 1.0;
// Spline points about this far apart.
constexpr qreal splineStep = 2.5;
// The arrow's head: each wing this far off the shaft, in radians.
constexpr qreal wingAngle = 0.5;

qreal distance(QPointF a, QPointF b)
{
    return std::hypot(a.x() - b.x(), a.y() - b.y());
}

qreal toSegment(QPointF p, QPointF a, QPointF b)
{
    const QPointF d = b - a;
    const qreal span = QPointF::dotProduct(d, d);
    const qreal t = span > 0 ? std::clamp(QPointF::dotProduct(p - a, d) / span, 0.0, 1.0) : 0.0;
    return distance(p, a + d * t);
}

// Between knot times ta and tb, the point of a and b at t.
QPointF blend(QPointF a, QPointF b, qreal ta, qreal tb, qreal t)
{
    return tb - ta < 1e-9 ? a : a * ((tb - t) / (tb - ta)) + b * ((t - ta) / (tb - ta));
}
} // namespace

InkStroke::InkStroke(InkKind kind, const QColor &color, float width, QPointF at)
    : m_kind(kind)
    , m_color(color)
    , m_width(width)
    , m_input{at}
{
    if (kind == InkKind::Arrow || kind == InkKind::Box || kind == InkKind::Pixel)
        m_input.push_back(at);
    else
        m_smooth.push_back(at);
}

InkStroke::InkStroke(const QString &text, const QFont &font, const QColor &color, QPointF at)
    : m_kind(InkKind::Text)
    , m_color(color)
    , m_width(0)
    , m_input{at}
    , m_finished(true)
    , m_text(text)
    , m_font(font)
{
}

bool InkStroke::append(QPointF p)
{
    if (m_finished || m_kind == InkKind::Text)
        return false;
    if (m_kind == InkKind::Arrow || m_kind == InkKind::Box || m_kind == InkKind::Pixel) {
        if (m_input.back() == p)
            return false;
        m_input.back() = p;
        return true;
    }
    if (distance(p, m_input.back()) < minStep)
        return false;
    m_input.push_back(p);
    // A segment is final once the point after its end has arrived.
    while (m_final + 2 < m_input.size())
        smoothSegment(m_final++, m_smooth);
    return true;
}

void InkStroke::finish()
{
    if (m_finished)
        return;
    m_finished = true;
    if (m_kind == InkKind::Pen || m_kind == InkKind::Marker)
        while (m_final + 1 < m_input.size())
            smoothSegment(m_final++, m_smooth);
}

// Segment j, from point j to point j + 1, as spline points after its
// start. A missing neighbour at either end is mirrored from the other
// side, so the curve leaves and reaches the ends straight.
void InkStroke::smoothSegment(size_t j, std::vector<QPointF> &out) const
{
    const size_t n = m_input.size();
    const QPointF p1 = m_input[j];
    const QPointF p2 = m_input[j + 1];
    const QPointF p0 = j > 0 ? m_input[j - 1] : p1 * 2 - p2;
    const QPointF p3 = j + 2 < n ? m_input[j + 2] : p2 * 2 - p1;
    // Centripetal knots: no cusps or loops on uneven spacing.
    const qreal t0 = 0;
    const qreal t1 = t0 + std::sqrt(distance(p0, p1));
    const qreal t2 = t1 + std::sqrt(distance(p1, p2));
    const qreal t3 = t2 + std::sqrt(distance(p2, p3));
    const int steps = std::clamp(int(std::ceil(distance(p1, p2) / splineStep)), 1, 24);
    for (int i = 1; i <= steps; ++i) {
        const qreal t = t1 + (t2 - t1) * qreal(i) / qreal(steps);
        const QPointF a1 = blend(p0, p1, t0, t1, t);
        const QPointF a2 = blend(p1, p2, t1, t2, t);
        const QPointF a3 = blend(p2, p3, t2, t3, t);
        const QPointF b1 = blend(a1, a2, t0, t2, t);
        const QPointF b2 = blend(a2, a3, t1, t3, t);
        out.push_back(i == steps ? p2 : blend(b1, b2, t1, t2, t));
    }
}

std::vector<QPointF> InkStroke::tail() const
{
    std::vector<QPointF> out;
    for (size_t j = m_final; j + 1 < m_input.size(); ++j)
        smoothSegment(j, out);
    return out;
}

std::vector<QPointF> InkStroke::path() const
{
    std::vector<QPointF> out = m_smooth;
    const std::vector<QPointF> rest = tail();
    out.insert(out.end(), rest.begin(), rest.end());
    return out;
}

bool InkStroke::empty() const
{
    if (m_kind == InkKind::Arrow)
        return distance(m_input[0], m_input[1]) < 4;
    if (m_kind == InkKind::Box || m_kind == InkKind::Pixel) {
        const QRectF r = area();
        return r.width() < 2 || r.height() < 2;
    }
    return m_kind == InkKind::Text && m_text.isEmpty();
}

std::vector<std::vector<QPointF>> InkStroke::lines() const
{
    switch (m_kind) {
    case InkKind::Pen:
    case InkKind::Marker:
        return {path()};
    case InkKind::Arrow: {
        const QPointF s = m_input[0];
        const QPointF e = m_input[1];
        const qreal length = distance(s, e);
        if (length < 1)
            return {};
        const QPointF u = (e - s) / length;
        const qreal wing = std::min(std::max(14.0, 3.2 * qreal(m_width)), 0.6 * length);
        const qreal c = std::cos(wingAngle);
        const qreal sn = std::sin(wingAngle);
        const QPointF left(u.x() * c - u.y() * sn, u.x() * sn + u.y() * c);
        const QPointF right(u.x() * c + u.y() * sn, -u.x() * sn + u.y() * c);
        return {{s, e}, {e - left * wing, e, e - right * wing}};
    }
    case InkKind::Box: {
        const QRectF r = area();
        return {{r.topLeft(), r.topRight(), r.bottomRight(), r.bottomLeft()}};
    }
    case InkKind::Pixel:
    case InkKind::Text:
        break;
    }
    return {};
}

QRectF InkStroke::textBounds() const
{
    const QFontMetricsF metrics(m_font);
    return QRectF(at(), QSizeF(metrics.horizontalAdvance(m_text), metrics.height()));
}

QRectF InkStroke::area() const
{
    return m_input.size() < 2 ? QRectF() : QRectF(m_input[0], m_input[1]).normalized();
}

bool InkStroke::hits(QPointF p, float tolerance) const
{
    if (m_kind == InkKind::Text)
        return textBounds().adjusted(-tolerance, -tolerance, tolerance, tolerance).contains(p);
    if (m_kind == InkKind::Pixel)
        return area().adjusted(-tolerance, -tolerance, tolerance, tolerance).contains(p);
    const qreal reach = m_width / 2 + tolerance;
    for (const std::vector<QPointF> &line : lines()) {
        if (line.empty())
            continue;
        if (line.size() == 1 && distance(p, line[0]) <= reach)
            return true;
        const size_t segments = closed() ? line.size() : line.size() - 1;
        for (size_t j = 0; j < segments; ++j)
            if (toSegment(p, line[j], line[(j + 1) % line.size()]) <= reach)
                return true;
    }
    return false;
}
