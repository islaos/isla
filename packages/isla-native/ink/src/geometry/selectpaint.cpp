// SelectPaint: the selection's rectangle nodes, made once and then only moved and recolored.
#include "selectpaint.h"

#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgnode.h>
#include <QtQuick/qsgrectanglenode.h>

#include <array>

namespace {
// Dim 4, dark edge 4, outline 4, thirds 4, handle borders 8, handle
// fills 8.
constexpr int nodeCount = 32;
constexpr qreal outline = 2;
constexpr qreal handle = 10;
const QColor edgeColor(0, 0, 0, 115);
const QColor thirdColor(255, 255, 255, 115);

// The four bands of `outer` around `inner` (inner within outer).
std::array<QRectF, 4> around(const QRectF &outer, const QRectF &inner)
{
    return {QRectF(outer.left(), outer.top(), outer.width(), inner.top() - outer.top()),
            QRectF(outer.left(), inner.bottom(), outer.width(), outer.bottom() - inner.bottom()),
            QRectF(outer.left(), inner.top(), inner.left() - outer.left(), inner.height()),
            QRectF(inner.right(), inner.top(), outer.right() - inner.right(), inner.height())};
}

std::array<QPointF, 8> handlePoints(const QRectF &r)
{
    const QPointF c = r.center();
    return {r.topLeft(),     QPointF(c.x(), r.top()),    r.topRight(),   QPointF(r.right(), c.y()),
            r.bottomRight(), QPointF(c.x(), r.bottom()), r.bottomLeft(), QPointF(r.left(), c.y())};
}

void set(QSGNode *root, int i, const QRectF &r, const QColor &color)
{
    auto *node = static_cast<QSGRectangleNode *>(root->childAtIndex(i));
    const QRectF rect = r.isValid() ? r : QRectF();
    if (node->rect() != rect)
        node->setRect(rect);
    if (node->color() != color)
        node->setColor(color);
}
} // namespace

QSGNode *SelectPaint::update(QSGNode *root, QQuickWindow *window, const SelectLook &look)
{
    if (!root) {
        root = new QSGNode;
        for (int i = 0; i < nodeCount; ++i)
            root->appendChildNode(window->createRectangleNode());
    }
    for (int i = 0; i < nodeCount; ++i)
        set(root, i, QRectF(), Qt::transparent);
    if (!look.shown)
        return root;
    const QRectF all(QPointF(0, 0), look.size);
    const QRectF lit = look.lit.intersected(all);
    if (lit.isEmpty()) {
        set(root, 0, all, look.dim);
        return root;
    }
    const std::array<QRectF, 4> dims = around(all, lit);
    const QRectF line = lit.adjusted(-outline, -outline, outline, outline);
    const std::array<QRectF, 4> lines = around(line, lit);
    const std::array<QRectF, 4> edges = around(line.adjusted(-1, -1, 1, 1), line);
    for (int i = 0; i < 4; ++i) {
        set(root, i, dims[size_t(i)], look.dim);
        set(root, 4 + i, edges[size_t(i)], edgeColor);
        set(root, 8 + i, lines[size_t(i)], look.window ? look.accent : look.line);
    }
    if (look.thirds) {
        for (int k = 1; k <= 2; ++k) {
            set(root, 11 + k, QRectF(lit.left() + lit.width() * k / 3, lit.top(), 1, lit.height()), thirdColor);
            set(root, 13 + k, QRectF(lit.left(), lit.top() + lit.height() * k / 3, lit.width(), 1), thirdColor);
        }
    }
    if (look.handles) {
        const std::array<QPointF, 8> points = handlePoints(lit);
        for (int i = 0; i < 8; ++i) {
            const QRectF h(points[size_t(i)] - QPointF(handle / 2, handle / 2), QSizeF(handle, handle));
            set(root, 16 + i, h.adjusted(-1, -1, 1, 1), edgeColor);
            set(root, 24 + i, h, look.line);
        }
    }
    return root;
}
