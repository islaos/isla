// FrameSpring: the damped spring of shell/ui/Spring.qml, stepped by one window's frames only.
#pragma once

#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>

#include "windowclock.h"

// NativeSpring's motion (packages/isla-motion): the same closed form,
// settle test and 1/30 s cap per step, chasing `target` from `value` with
// `velocity`. It steps on `window`'s frames through a WindowClock, never
// on Qt's animation timer, so while it moves it wakes that window alone
// (docs/qt.md, "The animation driver"). Moving without a window it waits
// for one, and its window going rests it on its target; `snaps` (reduced
// motion) and `follow` jump to every new target, and `follow` turning on
// jumps to the current one. A target set before the component
// completes is where it starts.
class FrameSpring : public QObject, public QQmlParserStatus, public FrameClient
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(qreal target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(qreal value READ value WRITE setValue NOTIFY valueChanged)
    Q_PROPERTY(qreal velocity READ velocity WRITE setVelocity NOTIFY velocityChanged)
    Q_PROPERTY(qreal response MEMBER m_response NOTIFY paramsChanged)
    Q_PROPERTY(qreal dampingFraction MEMBER m_dampingFraction NOTIFY paramsChanged)
    Q_PROPERTY(qreal epsilon MEMBER m_epsilon NOTIFY paramsChanged)
    Q_PROPERTY(bool snaps MEMBER m_snaps NOTIFY paramsChanged)
    Q_PROPERTY(bool follow READ follow WRITE setFollow NOTIFY followChanged)
    Q_PROPERTY(QObject *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(bool moving READ moving NOTIFY movingChanged)

public:
    explicit FrameSpring(QObject *parent = nullptr);
    ~FrameSpring() override;

    qreal target() const { return m_target; }
    void setTarget(qreal target);
    qreal value() const { return m_value; }
    void setValue(qreal value);
    qreal velocity() const { return m_velocity; }
    void setVelocity(qreal velocity);
    QObject *window() const { return m_window; }
    void setWindow(QObject *window);
    bool moving() const { return m_moving; }
    bool follow() const { return m_follow; }
    void setFollow(bool follow);

    // Jumps to the target and stops.
    Q_INVOKABLE void snap();
    // Sets it moving with its current velocity, even on its target (add
    // to `velocity` first).
    Q_INVOKABLE void kick() { setMoving(true); }
    // Advances the spring by `dt` seconds, as one frame does.
    Q_INVOKABLE void step(qreal dt);

    void classBegin() override {}
    void componentComplete() override;
    void frame(qint64 nowNs) override;

signals:
    void targetChanged();
    void valueChanged();
    void velocityChanged();
    void paramsChanged();
    void followChanged();
    void windowChanged();
    void movingChanged();

private:
    void setMoving(bool moving);
    void windowGone();
    void restLater();
    void attach();
    void detach();

    QPointer<QObject> m_window;
    QPointer<WindowClock> m_clock;
    qint64 m_prevNs = 0;
    qreal m_target = 0;
    qreal m_value = 0;
    qreal m_velocity = 0;
    qreal m_response = 0.42;
    qreal m_dampingFraction = 0.8;
    qreal m_epsilon = 0.04;
    bool m_snaps = false;
    bool m_follow = false;
    bool m_moving = false;
    bool m_ready = false;
};
