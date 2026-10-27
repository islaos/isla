// ViewMinimap: following the port, the picture's fitted rectangle, the node's layout and the press or drag that moves the view.
#include "viewminimap.h"

#include "minimapnode.h"
#include "viewport.h"

#include <QtGui/qevent.h>

#include <algorithm>

ViewMinimap::ViewMinimap(QQuickItem *parent) : QQuickItem(parent)
{
    setFlag(ItemHasContents, true);
    setAcceptedMouseButtons(Qt::LeftButton);
}

void ViewMinimap::setPort(ViewPort *port)
{
    if (m_port == port)
        return;
    disconnect(m_viewMoved);
    disconnect(m_sizeChanged);
    m_port = port;
    if (m_port) {
        m_viewMoved = connect(m_port, &ViewPort::viewChanged, this, &QQuickItem::update);
        m_sizeChanged = connect(m_port, &ViewPort::contentSizeChanged, this, &QQuickItem::update);
    }
    emit portChanged();
    update();
}

void ViewMinimap::setSource(QQuickItem *source)
{
    if (m_source == source)
        return;
    m_source = source;
    emit sourceChanged();
    update();
}

void ViewMinimap::setFrameColor(const QColor &color)
{
    if (m_frameColor == color)
        return;
    m_frameColor = color;
    emit colorsChanged();
    update();
}

void ViewMinimap::setDimColor(const QColor &color)
{
    if (m_dimColor == color)
        return;
    m_dimColor = color;
    emit colorsChanged();
    update();
}

// The picture fitted in the item, aspect kept, centred.
QRectF ViewMinimap::pictureRect() const
{
    if (!m_port || m_port->contentWidth() <= 0 || m_port->contentHeight() <= 0)
        return {};
    const qreal cw = m_port->contentWidth(), ch = m_port->contentHeight();
    const qreal s = std::min(width() / cw, height() / ch);
    const QSizeF size(cw * s, ch * s);
    return QRectF(QPointF((width() - size.width()) / 2, (height() - size.height()) / 2), size);
}

QSGNode *ViewMinimap::updatePaintNode(QSGNode *old, UpdatePaintNodeData *)
{
    const QRectF picture = pictureRect();
    if (!m_port || !m_source || picture.isEmpty() || !m_source->isTextureProvider()) {
        delete old;
        return nullptr;
    }
    auto *node = old ? static_cast<MinimapNode *>(old) : new MinimapNode(window());
    node->setProvider(m_source->textureProvider());
    const QRectF v = m_port->viewRect();
    const QRectF view(picture.left() + v.left() * picture.width(), picture.top() + v.top() * picture.height(), v.width() * picture.width(),
                      v.height() * picture.height());
    node->layout(picture, view, m_dimColor, m_frameColor, 2);
    return node;
}

void ViewMinimap::moveTo(QPointF at, bool glide)
{
    const QRectF picture = pictureRect();
    if (!m_port || picture.isEmpty())
        return;
    const QPointF n((at.x() - picture.left()) / picture.width(), (at.y() - picture.top()) / picture.height());
    m_port->centerOn(QPointF(std::clamp(n.x(), 0.0, 1.0), std::clamp(n.y(), 0.0, 1.0)), glide);
}

void ViewMinimap::mousePressEvent(QMouseEvent *event)
{
    moveTo(event->position(), true);
    event->accept();
}

void ViewMinimap::mouseMoveEvent(QMouseEvent *event)
{
    moveTo(event->position(), false);
    event->accept();
}
