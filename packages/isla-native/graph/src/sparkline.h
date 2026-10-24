// Sparkline: a live graph drawn by the scene graph, a line over a filled area, from a list of samples.
#pragma once

#include <QtCore/qlist.h>
#include <QtGui/qcolor.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

class QSGGeometry;

// `values` are the samples, oldest first (the island keeps the ring of
// them and hands over a new list per sample). The newest sits at the
// right edge and the older ones step left, `count` slots across the
// width, so a history still filling up grows from the right; only the
// last `count` values are drawn. Values map from 0 at the bottom to
// `ceiling` at the top (clamped). The geometry (an antialiased line
// `lineWidth` wide in `lineColor` over the area under it in `fillColor`)
// is rebuilt only when the values change, the item resizes or a property
// changes: nothing runs per frame. Hidden, it defers the rebuild until it
// shows again.
class Sparkline : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QList<qreal> values READ values WRITE setValues NOTIFY valuesChanged)
    Q_PROPERTY(int count READ count WRITE setCount NOTIFY countChanged)
    Q_PROPERTY(qreal ceiling READ ceiling WRITE setCeiling NOTIFY ceilingChanged)
    Q_PROPERTY(qreal lineWidth READ lineWidth WRITE setLineWidth NOTIFY lineWidthChanged)
    Q_PROPERTY(QColor lineColor READ lineColor WRITE setLineColor NOTIFY lineColorChanged)
    Q_PROPERTY(QColor fillColor READ fillColor WRITE setFillColor NOTIFY fillColorChanged)

public:
    explicit Sparkline(QQuickItem *parent = nullptr);

    QList<qreal> values() const { return m_values; }
    void setValues(const QList<qreal> &values);
    int count() const { return m_count; }
    void setCount(int count);
    qreal ceiling() const { return m_ceiling; }
    void setCeiling(qreal ceiling);
    qreal lineWidth() const { return m_lineWidth; }
    void setLineWidth(qreal lineWidth);
    QColor lineColor() const { return m_lineColor; }
    void setLineColor(const QColor &color);
    QColor fillColor() const { return m_fillColor; }
    void setFillColor(const QColor &color);

signals:
    void valuesChanged();
    void countChanged();
    void ceilingChanged();
    void lineWidthChanged();
    void lineColorChanged();
    void fillColorChanged();

protected:
    QSGNode *updatePaintNode(QSGNode *old, UpdatePaintNodeData *) override;
    void geometryChange(const QRectF &next, const QRectF &previous) override;
    void itemChange(ItemChange change, const ItemChangeData &value) override;

private:
    void refresh();
    void build(QSGGeometry *geometry, int n) const;

    QList<qreal> m_values;
    int m_count = 40;
    qreal m_ceiling = 100;
    qreal m_lineWidth = 1.6;
    QColor m_lineColor = Qt::white;
    QColor m_fillColor = Qt::transparent;
    // A change arrived while hidden: rebuild once shown.
    bool m_stale = false;
};
