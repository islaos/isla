// RowWindow: the rows of a long list that are in view (plus a buffer), followed from a spring's offset in C++.
#pragma once

#include <QtCore/qlist.h>
#include <QtCore/qmetaobject.h>
#include <QtCore/qpointer.h>
#include <QtCore/qstringlist.h>
#include <QtCore/qtimer.h>
#include <QtQml/qqml.h>
#include <QtQuick/qquickitem.h>

// `tops` holds every row's y plus the total height as its last entry. The
// offset is `source`'s real property `sourceProperty`, followed through its
// notify signal, so no QML or JavaScript runs per frame. Each output is
// notified only when it changes; `content` (optional) is moved to
// y = -position in C++. `moving` is true while the offset changes and turns
// false 700 ms after the last change (one single-shot timer).
class RowWindow : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(QList<qreal> tops READ tops WRITE setTops NOTIFY topsChanged)
    Q_PROPERTY(QStringList keys READ keys WRITE setKeys NOTIFY keysChanged)
    Q_PROPERTY(QObject *source READ source WRITE setSource NOTIFY sourceChanged)
    Q_PROPERTY(QString sourceProperty READ sourceProperty WRITE setSourceProperty NOTIFY sourcePropertyChanged)
    Q_PROPERTY(qreal viewport READ viewport WRITE setViewport NOTIFY viewportChanged)
    Q_PROPERTY(qreal buffer READ buffer WRITE setBuffer NOTIFY bufferChanged)
    Q_PROPERTY(QQuickItem *content READ content WRITE setContent NOTIFY contentChanged)
    Q_PROPERTY(qreal position READ position NOTIFY positionChanged)
    Q_PROPERTY(int first READ first NOTIFY firstChanged)
    Q_PROPERTY(int last READ last NOTIFY lastChanged)
    Q_PROPERTY(QString key READ key NOTIFY keyChanged)
    Q_PROPERTY(bool moving READ moving NOTIFY movingChanged)
    Q_PROPERTY(bool atStart READ atStart NOTIFY atStartChanged)
    Q_PROPERTY(bool atEnd READ atEnd NOTIFY atEndChanged)

public:
    explicit RowWindow(QObject *parent = nullptr);

    QList<qreal> tops() const { return m_tops; }
    QStringList keys() const { return m_keys; }
    QObject *source() const { return m_source; }
    QString sourceProperty() const { return m_sourceProperty; }
    qreal viewport() const { return m_viewport; }
    qreal buffer() const { return m_buffer; }
    QQuickItem *content() const { return m_content; }
    qreal position() const { return m_position; }
    int first() const { return m_first; }
    int last() const { return m_last; }
    QString key() const { return m_key; }
    bool moving() const { return m_moving; }
    bool atStart() const { return m_atStart; }
    bool atEnd() const { return m_atEnd; }

    void setTops(const QList<qreal> &tops);
    void setKeys(const QStringList &keys);
    void setSource(QObject *source);
    void setSourceProperty(const QString &name);
    void setViewport(qreal viewport);
    void setBuffer(qreal buffer);
    void setContent(QQuickItem *content);

    // The row containing y, clamped to [0, rows - 1]; -1 with no rows.
    Q_INVOKABLE int rowAt(qreal y) const;
    // tops[row] with row clamped; 0 with no rows.
    Q_INVOKABLE qreal topOf(int row) const;

signals:
    void topsChanged();
    void keysChanged();
    void sourceChanged();
    void sourcePropertyChanged();
    void viewportChanged();
    void bufferChanged();
    void contentChanged();
    void positionChanged();
    void firstChanged();
    void lastChanged();
    void keyChanged();
    void movingChanged();
    void atStartChanged();
    void atEndChanged();

private slots:
    void sourceMoved();
    void sourceDestroyed();

private:
    int rows() const { return m_tops.isEmpty() ? 0 : int(m_tops.size()) - 1; }
    void attach();
    void setPosition(qreal position);
    void setMoving(bool moving);
    void update();

    QList<qreal> m_tops;
    QStringList m_keys;
    QPointer<QObject> m_source;
    QString m_sourceProperty = QStringLiteral("value");
    QMetaProperty m_property;
    QMetaObject::Connection m_moved;
    QMetaObject::Connection m_destroyed;
    QPointer<QQuickItem> m_content;
    QTimer m_idle;
    qreal m_viewport = 0;
    qreal m_buffer = 0;
    qreal m_position = 0;
    int m_first = 0;
    int m_last = -1;
    QString m_key;
    bool m_moving = false;
    bool m_atStart = true;
    bool m_atEnd = true;
};
