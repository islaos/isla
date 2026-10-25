// Oscillator: a raised sine (optionally deepened by a second one) written straight into a QML property, stepped by one window's frames.
#pragma once

#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>
#include <QtQml/qqmlproperty.h>

#include "windowclock.h"

// Writes, on every frame of `window` while `running`, into `target`'s
// `property`:
//   from + (to - from) * w(speed * t + phase) * (1 - depth + depth * w(modSpeed * t + modPhase))
// with w(x) = (1 + sin x) / 2 and t the seconds it has run. A wave QML would otherwise
// recompute in a binding per frame (a phase-shifted sin^2, a product of
// two sines) costs no script at all. Stopped, `t` keeps its place
// (`resume`, the default) or starts over at 0 on the next start;
// restart() puts it back at 0. While `enabled` is false nothing is written;
// turning it on, setting a parameter or restart() writes the current value
// at once. Its window's frames are its clock (WindowClock): it never runs
// on Qt's animation timer, so it wakes no other window, and without a
// window nothing moves.
class Oscillator : public QObject, public QQmlParserStatus, public FrameClient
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
    void frame(qint64 nowNs) override;

signals:
    void targetChanged();
    void propertyChanged();
    void paramsChanged();
    void windowChanged();
    void runningChanged();
    void resumeChanged();
    void enabledChanged();

private:
    void bind();
    void attach();
    void detach();
    void write();
    void setParam(qreal &field, qreal value);

    QPointer<QObject> m_window;
    QPointer<WindowClock> m_clock;
    // The time at the last start, and that start in ns.
    qreal m_base = 0;
    qint64 m_startNs = 0;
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
    bool m_running = false;
    bool m_resume = true;
    bool m_enabled = true;
    bool m_ready = false;
};
