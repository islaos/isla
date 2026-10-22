// NativeSpring: the damped spring behind shell/ui/Spring.qml, stepped in C++ on Qt's animation clock.
#pragma once

#include <QtCore/qabstractanimation.h>
#include <QtCore/qelapsedtimer.h>
#include <QtCore/qobject.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>

class NativeSpring;

// The clock's tick: an animation that never ends, whose every update is one
// tick of Qt's animation clock (QUnifiedTimer), the one FrameAnimation and
// every QML animation run on. Public QtCore API, so the module builds
// against any Qt 6 without its private headers.
class SpringClock : public QAbstractAnimation
{
public:
    explicit SpringClock(NativeSpring *spring) : m_spring(spring) {}
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int) override;

private:
    NativeSpring *m_spring;
};

// A damped spring that chases `target`, solved in closed form every frame.
// See shell/ui/Spring.qml for the model and the properties; this is its
// engine, with no JavaScript on the per frame path.
class NativeSpring : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(qreal target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(qreal value READ value WRITE setValue NOTIFY valueChanged)
    Q_PROPERTY(qreal velocity READ velocity WRITE setVelocity NOTIFY velocityChanged)
    Q_PROPERTY(qreal response READ response WRITE setResponse NOTIFY responseChanged)
    Q_PROPERTY(qreal dampingFraction READ dampingFraction WRITE setDampingFraction NOTIFY dampingFractionChanged)
    Q_PROPERTY(qreal epsilon READ epsilon WRITE setEpsilon NOTIFY epsilonChanged)
    Q_PROPERTY(bool follow READ follow WRITE setFollow NOTIFY followChanged)
    Q_PROPERTY(bool snaps READ snaps WRITE setSnaps NOTIFY snapsChanged)
    Q_PROPERTY(QObject *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(bool moving READ moving NOTIFY movingChanged)

public:
    explicit NativeSpring(QObject *parent = nullptr);
    ~NativeSpring() override;

    qreal target() const { return m_target; }
    void setTarget(qreal target);
    qreal value() const { return m_value; }
    void setValue(qreal value);
    qreal velocity() const { return m_velocity; }
    void setVelocity(qreal velocity);
    qreal response() const { return m_response; }
    void setResponse(qreal response);
    qreal dampingFraction() const { return m_dampingFraction; }
    void setDampingFraction(qreal dampingFraction);
    qreal epsilon() const { return m_epsilon; }
    void setEpsilon(qreal epsilon);
    bool follow() const { return m_follow; }
    void setFollow(bool follow);
    bool snaps() const { return m_snaps; }
    void setSnaps(bool snaps);
    QObject *window() const { return m_window; }
    void setWindow(QObject *window);
    bool moving() const { return m_moving; }

    Q_INVOKABLE void snap();
    Q_INVOKABLE void step(qreal dt);
    Q_INVOKABLE void kick();

    void classBegin() override;
    void componentComplete() override {}

signals:
    void targetChanged();
    void valueChanged();
    void velocityChanged();
    void responseChanged();
    void dampingFractionChanged();
    void epsilonChanged();
    void followChanged();
    void snapsChanged();
    void windowChanged();
    void movingChanged();

private slots:
    void completed();

private:
    friend class SpringClock;
    void tick();
    void setMoving(bool moving);
    void afterAnimating();

    SpringClock m_job{this};
    QElapsedTimer m_clock;
    qint64 m_prevTickNs = 0;
    QPointer<QObject> m_window;
    QMetaObject::Connection m_frames;
    qreal m_target = 0;
    qreal m_value = 0;
    qreal m_velocity = 0;
    qreal m_response = 0.42;
    qreal m_dampingFraction = 0.8;
    qreal m_epsilon = 0.04;
    qreal m_elapsed = 0;
    bool m_follow = false;
    bool m_snaps = false;
    bool m_moving = false;
    bool m_ready = false;
};
