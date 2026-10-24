// InkMesh: the strip, miter and cap math behind every stroke's triangles.
#include "inkmesh.h"

#include <algorithm>
#include <cmath>
#include <cstring>

namespace {
constexpr float pi = 3.14159265358979f;
// A miter never stretches past four half widths: a sharper corner (only
// the arrow's tip comes close) is clipped rather than spiking out.
constexpr float miterFloor = 0.25f;
} // namespace

InkMesh::InkMesh(const QColor &color, float halfWidth, float aa)
    : m_color(color)
    , m_outer(halfWidth + aa / 2)
    , m_core(std::max(0.0f, halfWidth - aa / 2))
    , m_coreAlpha(std::min(1.0f, 2 * halfWidth / aa))
{
}

// The scene graph's vertex colours are premultiplied.
quint32 InkMesh::vertex(Vec p, float alpha)
{
    const float a = float(m_color.alphaF()) * alpha;
    QSGGeometry::ColoredPoint2D v;
    v.set(p.x, p.y, uchar(m_color.redF() * a * 255 + 0.5f), uchar(m_color.greenF() * a * 255 + 0.5f),
          uchar(m_color.blueF() * a * 255 + 0.5f), uchar(a * 255 + 0.5f));
    m_vertices.push_back(v);
    return quint32(m_vertices.size() - 1);
}

// a-b on one side, c-d across from them.
void InkMesh::quad(quint32 a, quint32 b, quint32 c, quint32 d)
{
    m_indices.insert(m_indices.end(), {a, b, c, b, d, c});
}

// A disc sector around `center` from angle `from` over `sweep` radians:
// a core fan and its fringe ring.
void InkMesh::fan(Vec center, float from, float sweep)
{
    const int steps = std::clamp(int(std::ceil(std::abs(sweep) * m_outer / 2.5f)), 6, 48);
    const quint32 middle = vertex(center, m_coreAlpha);
    quint32 core = 0;
    quint32 edge = 0;
    for (int i = 0; i <= steps; ++i) {
        const float angle = from + sweep * float(i) / float(steps);
        const Vec dir{std::cos(angle), std::sin(angle)};
        const quint32 c = vertex({center.x + dir.x * m_core, center.y + dir.y * m_core}, m_coreAlpha);
        const quint32 e = vertex({center.x + dir.x * m_outer, center.y + dir.y * m_outer}, 0);
        if (i > 0) {
            m_indices.insert(m_indices.end(), {middle, core, c});
            quad(core, edge, c, e);
        }
        core = c;
        edge = e;
    }
}

void InkMesh::dot(QPointF center)
{
    fan({float(center.x()), float(center.y())}, 0, 2 * pi);
}

// Each point's offset along its normal: the segment's normal at an open
// end, the miter between two segments elsewhere.
std::vector<InkMesh::Vec> InkMesh::offsets(const std::vector<Vec> &p, bool closed) const
{
    const size_t m = p.size();
    const size_t segments = closed ? m : m - 1;
    std::vector<Vec> normal(segments);
    for (size_t j = 0; j < segments; ++j) {
        const Vec a = p[j];
        const Vec b = p[(j + 1) % m];
        const float length = std::hypot(b.x - a.x, b.y - a.y);
        normal[j] = {-(b.y - a.y) / length, (b.x - a.x) / length};
    }
    std::vector<Vec> out(m);
    for (size_t j = 0; j < m; ++j) {
        const bool first = j == 0;
        const bool last = j == m - 1;
        if (!closed && (first || last)) {
            out[j] = first ? normal[0] : normal[segments - 1];
            continue;
        }
        const Vec in = normal[first ? segments - 1 : j - 1];
        const Vec on = normal[closed && last ? m - 1 : j];
        Vec miter{in.x + on.x, in.y + on.y};
        const float length = std::hypot(miter.x, miter.y);
        if (length < 1e-4f) {
            out[j] = on;
            continue;
        }
        miter = {miter.x / length, miter.y / length};
        const float stretch = 1.0f / std::max(miter.x * on.x + miter.y * on.y, miterFloor);
        out[j] = {miter.x * stretch, miter.y * stretch};
    }
    return out;
}

void InkMesh::polyline(const std::vector<QPointF> &points, bool closed, bool caps)
{
    strip(points, closed, caps, caps, nullptr, nullptr);
}

// `before` and `after`, when given, are the path's points on each side of
// this piece: the ends then take the miter the whole path would have
// there, so two pieces meet edge to edge with no seam.
void InkMesh::strip(const std::vector<QPointF> &points, bool closed, bool capStart, bool capEnd, const QPointF *before,
                    const QPointF *after)
{
    // Repeated points carry no direction.
    std::vector<Vec> p;
    p.reserve(points.size() + 2);
    const auto add = [&p](QPointF q) {
        const Vec v{float(q.x()), float(q.y())};
        if (p.empty() || std::hypot(v.x - p.back().x, v.y - p.back().y) > 1e-3f)
            p.push_back(v);
    };
    if (before)
        add(*before);
    const size_t lo = p.size();
    for (const QPointF &q : points)
        add(q);
    const size_t hi = p.size();
    if (after)
        add(*after);
    if (hi - lo == 0)
        return;
    if (p.size() == 1) {
        dot(points.front());
        return;
    }
    closed = closed && !before && !after && p.size() > 2;
    const std::vector<Vec> off = offsets(p, closed);
    const size_t m = hi - lo;
    m_vertices.reserve(m_vertices.size() + 4 * m + (capStart || capEnd ? 200 : 0));
    m_indices.reserve(m_indices.size() + 18 * m + (capStart || capEnd ? 600 : 0));
    const quint32 base = quint32(m_vertices.size());
    for (size_t j = lo; j < hi; ++j) {
        const Vec o = off[j];
        vertex({p[j].x - o.x * m_outer, p[j].y - o.y * m_outer}, 0);
        vertex({p[j].x - o.x * m_core, p[j].y - o.y * m_core}, m_coreAlpha);
        vertex({p[j].x + o.x * m_core, p[j].y + o.y * m_core}, m_coreAlpha);
        vertex({p[j].x + o.x * m_outer, p[j].y + o.y * m_outer}, 0);
    }
    const size_t segments = closed ? m : m - 1;
    for (size_t j = 0; j < segments; ++j) {
        const quint32 a = base + quint32(4 * j);
        const quint32 b = base + quint32(4 * ((j + 1) % m));
        for (quint32 k = 0; k < 3; ++k)
            quad(a + k, a + k + 1, b + k, b + k + 1);
    }
    if (closed)
        return;
    // The start's normal turned a quarter forward points back along the
    // stroke, the end's turned a quarter back points onward: each cap
    // sweeps half a turn from its normal's side across the end.
    if (capStart)
        fan(p[lo], std::atan2(off[lo].y, off[lo].x), pi);
    if (capEnd)
        fan(p[hi - 1], std::atan2(off[hi - 1].y, off[hi - 1].x), -pi);
}

void InkMesh::fill(QSGGeometry *geometry) const
{
    geometry->allocate(int(m_vertices.size()), int(m_indices.size()));
    if (!m_vertices.empty())
        std::memcpy(geometry->vertexDataAsColoredPoint2D(), m_vertices.data(),
                    m_vertices.size() * sizeof(QSGGeometry::ColoredPoint2D));
    if (!m_indices.empty())
        std::memcpy(geometry->indexDataAsUInt(), m_indices.data(), m_indices.size() * sizeof(quint32));
}
