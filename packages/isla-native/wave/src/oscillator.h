// Oscillator: a raised sine (optionally deepened by a second one) written straight into a QML property on Qt's animation clock.
#pragma once

#include <QtCore/qabstractanimation.h>
#include <QtCore/qelapsedtimer.h>
#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>
#include <QtQml/qqmlproperty.h>

class Oscillator;

// The clock's tick: an animation that never ends, whose every update is one
// tick of Qt's animation clock (QUnifiedTimer), the one FrameAnimation and
// every QML animation run on. Public QtCore API, as NativeSpring's.
class OscillatorClock : public QAbstractAnimation
{
public:
    explicit OscillatorClock(Oscillator *oscillator) : m_oscillator(oscillator) {}
    int duration() const override { return -1; }

protected:
    void updateCurrentTime(int) override;

private:
    Oscillator *m_oscillator;
};

// Writes, on every tick while `running`, into `target`'s `property`:
//   from + (to - from) * w(speed * t + phase) * (1 - depth + depth * w(modSpeed * t + modPhase))
// with w(x) = (1 + sin x) / 2 and t the seconds the clock has run (frame
// times added up, like FrameAnimation's). A wave QML would otherwise
// recompute in a binding per frame (a phase-shifted sin^2, a product of
// two sines) costs no script at all. Stopped, `t` keeps its place
// (`resume`, the default) or starts over at 0 on the next start;
// restart() puts it back at 0. While `enabled` is false nothing is written;
// turning it on, setting a parameter or restart() writes the current value
// at once. With a `window` (a QQuickWindow) the clock's time adds up and
// the value is written once per frame of that window, on its
// afterAnimating, as Spring.window does: Qt's clock ticks for every
// monitor's frames, and nothing is written while that window draws
// nothing.
class Oscillator : public QObject, public QQmlParserStatus
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QObject *target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(QString property READ property WRITE setProperty NOTIFY propertyChanged)
    Q_PROPERTY(qreal from READ from WRITE setFrom NOTIFY paramsChanged)
    Q_PROPERTY(qreal to READ to WRITE setTo NOTIFY paramsChanged)
    Q_PROPERTY(qreal speed READ speed WRITE setSpeed NOTIFY paramsChanged)
    Q_PROPERTY(qreal phase READ phase WRITE setPhase NOTIFY paramsChanged)
    Q_PROPERTY(qreal depth READ depth WRITE setDepth NOTIFY paramsChanged)
    Q_PROPERTY(qreal modSpeed READ modSpeed WRITE setModSpeed NOTIFY paramsChanged)
    Q_PROPERTY(qreal modPhase READ modPhase WRITE setModPhase NOTIFY paramsChanged)
    Q_PROPERTY(QObject *window READ window WRITE setWindow NOTIFY windowChanged)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(bool resume READ resume WRITE setResume NOTIFY resumeChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)

public:
    explicit Oscillator(QObject *parent = nullptr);
    ~Oscillator() override;

    QObject *target() const { return m_target; }
    void setTarget(QObject *target);
    QString property() const { return m_property; }
    void setProperty(const QString &property);
    qreal from() const { return m_from; }
    void setFrom(qreal from);
    qreal to() const { return m_to; }
    void setTo(qreal to);
    qreal speed() const { return m_speed; }
    void setSpeed(qreal speed);
    qreal phase() const { return m_phase; }
    void setPhase(qreal phase);
    qreal depth() const { return m_depth; }
    void setDepth(qreal depth);
    qreal modSpeed() const { return m_modSpeed; }
    void setModSpeed(qreal modSpeed);
    qreal modPhase() const { return m_modPhase; }
    void setModPhase(qreal modPhase);
    bool running() const { return m_running; }
    void setRunning(bool running);
    bool resume() const { return m_resume; }
    void setResume(bool resume);
    QObject *window() const { return m_window; }
    void setWindow(QObject *window);
    bool enabled() const { return m_enabled; }
    void setEnabled(bool enabled);

    Q_INVOKABLE void restart();
    Q_INVOKABLE qreal valueAt(qreal t) const;

    void classBegin() override {}
    void componentComplete() override;

signals:
    void targetChanged();
    void propertyChanged();
    void paramsChanged();
    void windowChanged();
    void runningChanged();
    void resumeChanged();
    void enabledChanged();

private:
    friend class OscillatorClock;
    void tick();
    void bind();
    void afterAnimating();
    void write();
    void setParam(qreal &field, qreal value);

    OscillatorClock m_job{this};
    QElapsedTimer m_clock;
    qint64 m_prevTickNs = 0;
    QPointer<QObject> m_window;
    QMetaObject::Connection m_frames;
    QPointer<QObject> m_target;
    QString m_property;
    QQmlProperty m_prop;
    qreal m_from = 0;
    qreal m_to = 1;
    qreal m_speed = 1;
    qreal m_phase = 0;
    qreal m_depth = 0;
    qreal m_modSpeed = 1;
    qreal m_modPhase = 0;
    qreal m_time = 0;
    bool m_pending = false;
    bool m_running = false;
    bool m_resume = true;
    bool m_enabled = true;
    bool m_ready = false;
};
