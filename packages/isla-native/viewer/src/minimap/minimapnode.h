// MinimapNode: the minimap's scene graph, the picture from a texture provider read in preprocess, the dimmed area outside the view and the view's frame.
#pragma once

#include <QtCore/qpointer.h>
#include <QtGui/qcolor.h>
#include <QtQuick/qsggeometry.h>
#include <QtQuick/qsgnode.h>
#include <QtQuick/qsgtexturematerial.h>
#include <QtQuick/qsgtextureprovider.h>

#include <array>

class QQuickWindow;
class QSGRectangleNode;

// The picture's texture is whatever the provider shows at render time
// (preprocess runs after every item synced), so the node never holds a
// texture its owner already let go; without one it draws a transparent
// pixel. Render thread.
class MinimapNode : public QSGNode
{
public:
    explicit MinimapNode(QQuickWindow *window);
    ~MinimapNode() override;

    void setProvider(QSGTextureProvider *provider) { m_provider = provider; }
    // `picture` the fitted picture, `view` the part in view (both in the
    // item's units), the colours of the dim and of the frame (`line` wide).
    void layout(const QRectF &picture, const QRectF &view, const QColor &dim, const QColor &frame, qreal line);
    void preprocess() override;

private:
    QSGGeometryNode *m_picture;
    QSGGeometry m_geometry;
    QSGOpaqueTextureMaterial m_opaque;
    QSGTextureMaterial m_material;
    QSGTexture *m_none;
    QPointer<QSGTextureProvider> m_provider;
    std::array<QSGRectangleNode *, 4> m_dims;
    std::array<QSGRectangleNode *, 4> m_frame;
};
