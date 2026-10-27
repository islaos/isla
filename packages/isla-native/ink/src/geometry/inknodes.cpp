// InkNodes: the pieces of a stroke's node, built from its path, its shape's lines or its text.
#include "inknodes.h"

#include "inkmesh.h"
#include "inkstroke.h"

#include <QtGui/qtextlayout.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsggeometry.h>
#include <QtQuick/qsgtextnode.h>
#include <QtQuick/qsgvertexcolormaterial.h>

#include <algorithm>

namespace {
QSGGeometryNode *geometryNode()
{
    auto *node = new QSGGeometryNode;
    auto *geometry =
        new QSGGeometry(QSGGeometry::defaultAttributes_ColoredPoint2D(), 0, 0, QSGGeometry::UnsignedIntType);
    geometry->setDrawingMode(QSGGeometry::DrawTriangles);
    node->setGeometry(geometry);
    node->setFlag(QSGNode::OwnsGeometry);
    node->setMaterial(new QSGVertexColorMaterial);
    node->setFlag(QSGNode::OwnsMaterial);
    return node;
}

void put(QSGNode *node, const InkMesh &mesh)
{
    auto *geometry = static_cast<QSGGeometryNode *>(node);
    mesh.fill(geometry->geometry());
    geometry->markDirty(QSGNode::DirtyGeometry);
}

// The node's first `count` children exist; the n-th is returned.
QSGNode *child(InkStrokeNode *node, int n, int count)
{
    while (node->childCount() < count)
        node->appendChildNode(geometryNode());
    return node->childAtIndex(n);
}

void text(InkStrokeNode *node, const InkStroke &stroke, QQuickWindow *window)
{
    if (node->childCount() > 0)
        return;
    QSGTextNode *t = window->createTextNode();
    t->setColor(stroke.color());
    QTextLayout layout(stroke.text(), stroke.font());
    layout.beginLayout();
    QTextLine line = layout.createLine();
    line.setPosition(QPointF(0, 0));
    layout.endLayout();
    t->addTextLayout(stroke.at(), &layout);
    node->appendChildNode(t);
}

void path(InkStrokeNode *node, const InkStroke &stroke, float aa)
{
    const std::vector<QPointF> &settled = stroke.settled();
    const std::vector<QPointF> tail = stroke.tail();
    const size_t s = settled.size();
    const size_t count = s + tail.size();
    const auto at = [&](size_t i) { return i < s ? settled[i] : tail[i - s]; };
    if (count == 1) {
        InkMesh mesh(stroke.color(), stroke.width() / 2, aa);
        mesh.dot(at(0));
        put(child(node, 0, 1), mesh);
        return;
    }
    const int pieces = int((count - 2) / InkNodes::piece) + 1;
    QSGNode *n = child(node, node->finalPieces, pieces);
    std::vector<QPointF> points;
    points.reserve(InkNodes::piece + 1);
    for (int k = node->finalPieces; k < pieces; ++k, n = n->nextSibling()) {
        const size_t from = size_t(k) * InkNodes::piece;
        const size_t to = std::min(from + InkNodes::piece, count - 1);
        points.clear();
        for (size_t i = from; i <= to; ++i)
            points.push_back(at(i));
        const QPointF before = from > 0 ? at(from - 1) : QPointF();
        const QPointF after = to + 1 < count ? at(to + 1) : QPointF();
        InkMesh mesh(stroke.color(), stroke.width() / 2, aa);
        mesh.strip(points, false, from == 0, to == count - 1, from > 0 ? &before : nullptr,
                   to + 1 < count ? &after : nullptr);
        put(n, mesh);
        if (k == node->finalPieces && (stroke.finished() || to + 1 < s))
            ++node->finalPieces;
    }
}
} // namespace

void InkNodes::update(InkStrokeNode *node, const InkStroke &stroke, QQuickWindow *window)
{
    const float aa = 1.0f / (window ? float(window->effectiveDevicePixelRatio()) : 1.0f);
    switch (stroke.kind()) {
    case InkKind::Text:
        if (window)
            text(node, stroke, window);
        return;
    case InkKind::Pen:
    case InkKind::Marker:
        path(node, stroke, aa);
        return;
    case InkKind::Arrow:
    case InkKind::Box: {
        InkMesh mesh(stroke.color(), stroke.width() / 2, aa);
        for (const std::vector<QPointF> &line : stroke.lines())
            mesh.polyline(line, stroke.closed(), !stroke.closed());
        put(child(node, 0, 1), mesh);
        return;
    }
    // The layer draws a pixelated area (InkCanvas::pixels); its node stays
    // empty, in step with the strokes.
    case InkKind::Pixel:
        return;
    }
}
