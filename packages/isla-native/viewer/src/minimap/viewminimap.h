// ViewMinimap: where a zoomed ViewPort looks, the picture fitted small from ViewImage's texture, the rest dimmed and the view framed, moved by a press or drag.
#pragma once

#include <QtCore/qpointer.h>
#include <QtGui/qcolor.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

#include "viewport.h"

// Follows the port in C++ (its viewChanged), so no QML binding runs on
// the view's rectangle; a press centres the view there gliding, a drag
// follows at once.
class ViewMinimap : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(ViewPort *port READ port WRITE setPort NOTIFY portChanged)
    // A texture provider (the ViewImage).
    Q_PROPERTY(QQuickItem *source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QColor frameColor READ frameColor WRITE setFrameColor NOTIFY colorsChanged)
    Q_PROPERTY(QColor dimColor READ dimColor WRITE setDimColor NOTIFY colorsChanged)

public:
    explicit ViewMinimap(QQuickItem *parent = nullptr);

    ViewPort *port() const { return m_port; }
    void setPort(ViewPort *port);
    QQuickItem *source() const { return m_source; }
    void setSource(QQuickItem *source);
    QColor frameColor() const { return m_frameColor; }
    void setFrameColor(const QColor &color);
    QColor dimColor() const { return m_dimColor; }
    void setDimColor(const QColor &color);

signals:
    void portChanged();
    void sourceChanged();
    void colorsChanged();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void mousePressEvent(QMouseEvent *event) override;
    void mouseMoveEvent(QMouseEvent *event) override;

private:
    QRectF pictureRect() const;
    void moveTo(QPointF at, bool glide);

    QPointer<ViewPort> m_port;
    QPointer<QQuickItem> m_source;
    QMetaObject::Connection m_viewMoved, m_sizeChanged;
    QColor m_frameColor = Qt::white;
    QColor m_dimColor = QColor(0, 0, 0, 115);
};
