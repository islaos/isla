// InkNodes: one stroke's scene graph nodes, a pen or highlighter path cut into fixed pieces that never change once the pointer has moved past them.
#pragma once

#include <QtQuick/qsgnode.h>

class InkStroke;
class QQuickWindow;

// A stroke's node: its pieces as children. A pen or highlighter path is
// cut every `InkNodes::piece` spline points, each piece sharing its end
// point with the next and taking the whole path's miter there, so they
// meet with no seam. A piece whose points and next neighbour are all
// settled (InkStroke::settled) is final: an update rebuilds only the
// pieces after the final ones, a fixed amount of work however long the
// stroke grows. An arrow or box is one small piece, a text one text node.
class InkStrokeNode : public QSGNode
{
public:
    explicit InkStrokeNode(quint64 strokeId) : id(strokeId) {}

    const quint64 id;
    // Leading pieces that will never change.
    int finalPieces = 0;
};

namespace InkNodes {
constexpr int piece = 64;

// Brings `node` up to `stroke`; the window gives the device pixel ratio
// and makes text nodes.
void update(InkStrokeNode *node, const InkStroke &stroke, QQuickWindow *window);
} // namespace InkNodes
