// Sparkline: the line and area geometry, rebuilt once per sample, never per frame.
#include "sparkline.h"

#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsggeometry.h>
#include <QtQuick/qsgnode.h>
#include <QtQuick/qsgvertexcolormaterial.h>

#include <algorithm>
#include <cmath>
#include <vector>

namespace {
struct Vec
{
    float x;
    float y;
};

Vec operator+(Vec a, Vec b)
{
    return {a.x + b.x, a.y + b.y};
}
Vec operator-(Vec a, Vec b)
{
    return {a.x - b.x, a.y - b.y};
}
Vec operator*(Vec a, float s)
{
    return {a.x * s, a.y * s};
}
float dot(Vec a, Vec b)
{
    return a.x * b.x + a.y * b.y;
}

Vec normalized(Vec v)
{
    const float length = std::sqrt(dot(v, v));
    return length > 1e-6f ? v * (1.0f / length) : Vec{0, -1};
}

// The scene graph's vertex colours are premultiplied.
void put(QSGGeometry::ColoredPoint2D &v, Vec p, const QColor &c, float alpha)
{
    const float a = float(c.alphaF()) * alpha;
    v.set(p.x, p.y, uchar(c.redF() * a * 255 + 0.5f), uchar(c.greenF() * a * 255 + 0.5f),
          uchar(c.blueF() * a * 255 + 0.5f), uchar(a * 255 + 0.5f));
}

// How far a point's edges sit along its normal: the segment's normal at
// the ends, the miter between two segments elsewhere, its stretch capped
// so a sharp spike does not shoot out.
std::vector<Vec> offsets(const std::vector<Vec> &points)
{
    const size_t m = points.size();
    std::vector<Vec> normals(m - 1);
    for (size_t j = 0; j + 1 < m; ++j) {
        const Vec d = normalized(points[j + 1] - points[j]);
        normals[j] = {-d.y, d.x};
    }
    std::vector<Vec> out(m);
    out[0] = normals[0];
    out[m - 1] = normals[m - 2];
    for (size_t j = 1; j + 1 < m; ++j) {
        const Vec miter = normalized(normals[j - 1] + normals[j]);
        out[j] = miter * (1.0f / std::max(dot(miter, normals[j]), 0.4f));
    }
    return out;
}
} // namespace

Sparkline::Sparkline(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents, true);
}

// A new list per sample: one rebuild, never per frame.
void Sparkline::setValues(const QList<qreal> &values)
{
    m_values = values;
    refresh();
    emit valuesChanged();
}

void Sparkline::setCount(int count)
{
    count = std::max(2, count);
    if (count == m_count)
        return;
    m_count = count;
    refresh();
    emit countChanged();
}

void Sparkline::setCeiling(qreal ceiling)
{
    if (qFuzzyCompare(ceiling, m_ceiling))
        return;
    m_ceiling = ceiling;
    refresh();
    emit ceilingChanged();
}

void Sparkline::setLineWidth(qreal lineWidth)
{
    if (qFuzzyCompare(lineWidth, m_lineWidth))
        return;
    m_lineWidth = lineWidth;
    refresh();
    emit lineWidthChanged();
}

void Sparkline::setLineColor(const QColor &color)
{
    if (color == m_lineColor)
        return;
    m_lineColor = color;
    refresh();
    emit lineColorChanged();
}

void Sparkline::setFillColor(const QColor &color)
{
    if (color == m_fillColor)
        return;
    m_fillColor = color;
    refresh();
    emit fillColorChanged();
}

// A hidden graph (a closed card, a page off screen) would still ask its
// window for a frame on every sample: it waits until it shows.
void Sparkline::refresh()
{
    if (isVisible())
        update();
    else
        m_stale = true;
}

void Sparkline::geometryChange(const QRectF &next, const QRectF &previous)
{
    if (next.size() != previous.size())
        refresh();
    QQuickItem::geometryChange(next, previous);
}

void Sparkline::itemChange(ItemChange change, const ItemChangeData &value)
{
    if (change == ItemVisibleHasChanged && value.boolValue && m_stale)
        update();
    QQuickItem::itemChange(change, value);
}

QSGNode *Sparkline::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    m_stale = false;
    const int held = std::min(int(m_values.size()), m_count);
    if (held == 0 || width() <= 0 || height() <= 0) {
        delete old;
        return nullptr;
    }
    auto *node = static_cast<QSGGeometryNode *>(old);
    if (!node) {
        node = new QSGGeometryNode;
        auto *geometry
            = new QSGGeometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), 0, 0, QSGGeometry::UnsignedShortType);
        geometry->setDrawingMode(QSGGeometry::DrawTriangles);
        node->setGeometry(geometry);
        node->setFlag(QSGNode::OwnsGeometry);
        node->setMaterial(new QSGVertexColorMaterial);
        node->setFlag(QSGNode::OwnsMaterial);
    }
    // One sample is drawn as a flat stretch of two.
    const int m = std::max(held, 2);
    node->geometry()->allocate(m * 6, (m - 1) * 24);
    build(node->geometry(), held);
    node->markDirty(QSGNode::DirtyGeometry);
    return node;
}

// Vertices: the area's top and bottom per point, then the line's four
// across it (outer fringe, core, core, outer fringe; the fringes fade to
// nothing over one device pixel, which antialiases the line). Triangles:
// two per area segment, then two per band of the line, three bands.
void Sparkline::build(QSGGeometry *geometry, int held) const
{
    const int m = std::max(held, 2);
    const float w = float(width());
    const float h = float(height());
    const float step = w / float(m_count - 1);
    const float dpr = window() ? float(window()->effectiveDevicePixelRatio()) : 1.0f;
    const float aa = 1.0f / dpr;
    const float half = float(m_lineWidth) / 2;
    const float outer = half + aa / 2;
    const float core = std::max(0.0f, half - aa / 2);
    const float coreAlpha = std::min(1.0f, float(m_lineWidth) / aa);
    const float top = float(m_ceiling > 0 ? m_ceiling : 1);

    std::vector<Vec> points(m);
    for (int j = 0; j < m; ++j) {
        const int n = int(m_values.size());
        const float v = float(held >= 2 ? m_values[n - held + j] : m_values[n - 1]);
        const float f = std::clamp(v / top, 0.0f, 1.0f);
        points[j] = {w - float(m - 1 - j) * step, outer + (1.0f - f) * (h - 2 * outer)};
    }
    const std::vector<Vec> normal = offsets(points);

    auto *v = geometry->vertexDataAsColoredPoint2D();
    const int base = 2 * m;
    for (int j = 0; j < m; ++j) {
        const Vec p = points[j];
        put(v[2 * j], p, m_fillColor, 1);
        put(v[2 * j + 1], {p.x, h}, m_fillColor, 1);
        put(v[base + 4 * j], p - normal[j] * outer, m_lineColor, 0);
        put(v[base + 4 * j + 1], p - normal[j] * core, m_lineColor, coreAlpha);
        put(v[base + 4 * j + 2], p + normal[j] * core, m_lineColor, coreAlpha);
        put(v[base + 4 * j + 3], p + normal[j] * outer, m_lineColor, 0);
    }

    quint16 *index = geometry->indexDataAsUShort();
    auto quad = [&index](int fromTop, int fromBottom, int toTop, int toBottom) {
        *index++ = quint16(fromTop);
        *index++ = quint16(fromBottom);
        *index++ = quint16(toTop);
        *index++ = quint16(fromBottom);
        *index++ = quint16(toBottom);
        *index++ = quint16(toTop);
    };
    for (int j = 0; j + 1 < m; ++j)
        quad(2 * j, 2 * j + 1, 2 * j + 2, 2 * j + 3);
    for (int j = 0; j + 1 < m; ++j)
        for (int k = 0; k < 3; ++k) {
            const int a = base + 4 * j + k;
            quad(a, a + 1, a + 4, a + 5);
        }
}
