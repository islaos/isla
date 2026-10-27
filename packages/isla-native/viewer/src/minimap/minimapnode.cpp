// MinimapNode: the picture's quad, its texture taken from the provider before each render, the four dims around the view and the four sides of its frame.
#include "minimapnode.h"

#include <QtGui/qimage.h>
#include <QtQuick/qquickwindow.h>
#include <QtQuick/qsgrectanglenode.h>

#include <algorithm>

MinimapNode::MinimapNode(QQuickWindow *window)
    : m_picture(new QSGGeometryNode), m_geometry(QSGGeometry::defaultAttributes_TexturedPoint2D(), 4)
{
    QImage none(1, 1, QImage::Format_ARGB32_Premultiplied);
    none.fill(Qt::transparent);
    m_none = window->createTextureFromImage(none);
    m_material.setTexture(m_none);
    m_opaque.setTexture(m_none);
    m_material.setFiltering(QSGTexture::Linear);
    m_opaque.setFiltering(QSGTexture::Linear);
    m_picture->setGeometry(&m_geometry);
    m_picture->setMaterial(&m_material);
    m_picture->setOpaqueMaterial(&m_opaque);
    appendChildNode(m_picture);
    for (auto &dim : m_dims) {
        dim = window->createRectangleNode();
        appendChildNode(dim);
    }
    for (auto &side : m_frame) {
        side = window->createRectangleNode();
        appendChildNode(side);
    }
    setFlag(UsePreprocess, true);
}

MinimapNode::~MinimapNode()
{
    // The children go with this node; the materials and geometry are
    // members, the fallback texture ours.
    removeAllChildNodes();
    delete m_picture;
    for (auto *n : m_dims)
        delete n;
    for (auto *n : m_frame)
        delete n;
    delete m_none;
}

void MinimapNode::layout(const QRectF &picture, const QRectF &view, const QColor &dim, const QColor &frame, qreal line)
{
    QSGGeometry::updateTexturedRectGeometry(&m_geometry, picture, QRectF(0, 0, 1, 1));
    m_picture->markDirty(QSGNode::DirtyGeometry);
    const QRectF v = view.intersected(picture);
    const QRectF dims[4] = {
        QRectF(picture.left(), picture.top(), picture.width(), v.top() - picture.top()),
        QRectF(picture.left(), v.bottom(), picture.width(), picture.bottom() - v.bottom()),
        QRectF(picture.left(), v.top(), v.left() - picture.left(), v.height()),
        QRectF(v.right(), v.top(), picture.right() - v.right(), v.height()),
    };
    const qreal w = std::min(line, std::min(v.width(), v.height()) / 2);
    const QRectF sides[4] = {
        QRectF(v.left(), v.top(), v.width(), w),
        QRectF(v.left(), v.bottom() - w, v.width(), w),
        QRectF(v.left(), v.top() + w, w, v.height() - 2 * w),
        QRectF(v.right() - w, v.top() + w, w, v.height() - 2 * w),
    };
    for (int i = 0; i < 4; i++) {
        m_dims[i]->setRect(dims[i].isValid() ? dims[i] : QRectF());
        m_dims[i]->setColor(dim);
        m_frame[i]->setRect(v.isEmpty() ? QRectF() : sides[i]);
        m_frame[i]->setColor(frame);
    }
}

void MinimapNode::preprocess()
{
    QSGTexture *tex = m_provider ? m_provider->texture() : nullptr;
    if (!tex)
        tex = m_none;
    if (m_material.texture() == tex)
        return;
    // A picture's chain samples smooth at the minimap's small size.
    const QSGTexture::Filtering mip = tex->hasMipmaps() ? QSGTexture::Linear : QSGTexture::None;
    m_material.setTexture(tex);
    m_opaque.setTexture(tex);
    m_material.setMipmapFiltering(mip);
    m_opaque.setMipmapFiltering(mip);
    m_picture->markDirty(QSGNode::DirtyMaterial);
}
