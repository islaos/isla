// ScrollThumb: a scroll bar's thumb that places itself along its track from a spring's offset, in C++.
#pragma once

#include <QtCore/qmetaobject.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

// y = round(clamp(position / range, 0, 1) * (track - height)), 0 when
// range <= 0, where position is `source`'s real property `sourceProperty`
// followed through its notify signal and track is its parent's height when
// 0. Placed again when the source, `range`, `track`, its height or (with no
// track) its parent's height change: no binding evaluated per frame.
class ScrollThumb : public QQuickItem
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QObject *source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QString sourceProperty READ sourceProperty WRITE setSourceProperty NOTIFY sourcePropertyChanged)
    Q_PROPERTY(qreal range READ range WRITE setRange NOTIFY rangeChanged)
    Q_PROPERTY(qreal track READ track WRITE setTrack NOTIFY trackChanged)
    // clamp(position / range, 0, 1), for one-off reads only.
    Q_PROPERTY(qreal fraction READ fraction NOTIFY fractionChanged)

public:
    explicit ScrollThumb(QQuickItem *parent = nullptr) : QQuickItem(parent) {}

    QObject *source() const { return m_source; }
    QString sourceProperty() const { return m_sourceProperty; }
    qreal range() const { return m_range; }
    qreal track() const { return m_track; }
    qreal fraction() const { return m_fraction; }

    void setSource(QObject *source);
    void setSourceProperty(const QString &name);
    void setRange(qreal range);
    void setTrack(qreal track);

signals:
    void sourceChanged();
    void sourcePropertyChanged();
    void rangeChanged();
    void trackChanged();
    void fractionChanged();

protected:
    void componentComplete() override;
    void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;
    void itemChange(ItemChange change, const ItemChangeData &data) override;

private slots:
    void place();
    void sourceDestroyed();

private:
    void attach();

    QPointer<QObject> m_source;
    QString m_sourceProperty = QStringLiteral("value");
    QMetaProperty m_property;
    QMetaObject::Connection m_moved;
    QMetaObject::Connection m_destroyed;
    QPointer<QQuickItem> m_span;
    QMetaObject::Connection m_spanHeight;
    qreal m_position = 0;
    qreal m_range = 0;
    qreal m_track = 0;
    qreal m_fraction = 0;
};
