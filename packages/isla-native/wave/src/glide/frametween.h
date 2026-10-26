// FrameTween: a property eased to `to` over `duration` ms whenever `to` changes, stepped by one window's frames only.
#pragma once

#include <QtCore/qeasingcurve.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>
#include <QtQml/qqmlproperty.h>

#include "windowclock.h"

// What `Behavior on x { NumberAnimation { duration; easing.type } }` does,
// without Qt's animation timer: when `to` changes, `target`'s `property`
// goes from wherever it is to `to` over `duration` ms on `easing` (an
// Easing type), written once per frame of `window` through a WindowClock,
// which wakes that window alone (docs/qt.md, "The animation driver"). A
// change mid-way starts again from where it is. As the component completes
// it writes `to` at once, and a zero `duration` always does. Running
// without a window it waits for one, its time already counting; its
// window going lands it on `to`.
class FrameTween : public QObject, public QQmlParserStatus, public FrameClient
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QObject *target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(QString property READ property WRITE setProperty NOTIFY targetChanged)
    Q_PROPERTY(qreal to READ to WRITE setTo NOTIFY toChanged)
    Q_PROPERTY(int duration MEMBER m_duration NOTIFY paramsChanged)
    Q_PROPERTY(int easing READ easing WRITE setEasing NOTIFY paramsChanged)
    Q_PROPERTY(QObject *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)

public:
    explicit FrameTween(QObject *parent = nullptr);
    ~FrameTween() override;

    QObject *target() const { return m_target; }
    void setTarget(QObject *target);
    QString property() const { return m_property; }
    void setProperty(const QString &property);
    qreal to() const { return m_to; }
    void setTo(qreal to);
    int easing() const { return int(m_curve.type()); }
    void setEasing(int easing);
    QObject *window() const { return m_window; }
    void setWindow(QObject *window);
    bool running() const { return m_running; }

    // The value `ms` into a tween from `from` to `to`.
    Q_INVOKABLE qreal valueAt(qreal from, qreal ms) const;
    // Lands on `to` at once, stopping any tween on the way.
    Q_INVOKABLE void jump() { finish(); }

    void classBegin() override {}
    void componentComplete() override;
    void frame(qint64 nowNs) override;

signals:
    void targetChanged();
    void toChanged();
    void paramsChanged();
    void windowChanged();
    void runningChanged();

private:
    void bind();
    void write(qreal value);
    void finish();
    void setRunning(bool running);
    void windowGone();
    void restLater();
    void attach();
    void detach();

    QPointer<QObject> m_target;
    QString m_property;
    QQmlProperty m_prop;
    QPointer<QObject> m_window;
    QPointer<WindowClock> m_clock;
    QEasingCurve m_curve{QEasingCurve::Linear};
    qint64 m_startNs = 0;
    qreal m_from = 0;
    qreal m_to = 0;
    int m_duration = 250;
    bool m_running = false;
    bool m_ready = false;
};
