// Oscillator: the wave, its clock and the direct property write.
#include "oscillator.h"

#include <QtQml/qqmlinfo.h>
#include <QtQuick/qquickwindow.h>

#include <cmath>

Oscillator::Oscillator(QObject *parent) : QObject(parent) {}

Oscillator::~Oscillator()
{
    m_job.stop();
}

void OscillatorClock::updateCurrentTime(int)
{
    m_oscillator->tick();
}

void Oscillator::componentComplete()
{
    m_ready = true;
    bind();
    if (m_running) {
        m_clock.start();
        m_prevTickNs = m_clock.nsecsElapsed();
        m_job.start();
    }
}

void Oscillator::setTarget(QObject *target)
{
    if (m_target == target)
        return;
    m_target = target;
    emit targetChanged();
    bind();
}

void Oscillator::setProperty(const QString &property)
{
    if (m_property == property)
        return;
    m_property = property;
    emit propertyChanged();
    bind();
}

// Resolves `target`'s `property` once; every write then goes straight to it.
void Oscillator::bind()
{
    if (!m_ready)
        return;
    m_prop = QQmlProperty();
    if (!m_target || m_property.isEmpty())
        return;
    m_prop = QQmlProperty(m_target, m_property);
    if (!m_prop.isValid() || !m_prop.isWritable()) {
        qmlWarning(this) << "no writable property \"" << m_property << "\" on its target";
        m_prop = QQmlProperty();
        return;
    }
    write();
}

void Oscillator::setParam(qreal &field, qreal value)
{
    if (field == value)
        return;
    field = value;
    emit paramsChanged();
    write();
}

void Oscillator::setFrom(qreal from)
{
    setParam(m_from, from);
}

void Oscillator::setTo(qreal to)
{
    setParam(m_to, to);
}

void Oscillator::setSpeed(qreal speed)
{
    setParam(m_speed, speed);
}

void Oscillator::setPhase(qreal phase)
{
    setParam(m_phase, phase);
}

void Oscillator::setDepth(qreal depth)
{
    setParam(m_depth, depth);
}

void Oscillator::setModSpeed(qreal modSpeed)
{
    setParam(m_modSpeed, modSpeed);
}

void Oscillator::setModPhase(qreal modPhase)
{
    setParam(m_modPhase, modPhase);
}

// FrameAnimation's running: a start measures the first tick from the
// moment it starts; a stop keeps the clock's time unless `resume` is off.
void Oscillator::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
    if (!m_ready)
        return;
    if (m_running) {
        m_clock.start();
        m_prevTickNs = m_clock.nsecsElapsed();
        m_job.start();
        if (!m_resume) {
            m_time = 0;
            write();
        }
    } else {
        m_job.stop();
    }
}

void Oscillator::setResume(bool resume)
{
    if (m_resume == resume)
        return;
    m_resume = resume;
    emit resumeChanged();
}

void Oscillator::setEnabled(bool enabled)
{
    if (m_enabled == enabled)
        return;
    m_enabled = enabled;
    emit enabledChanged();
    write();
}

void Oscillator::setWindow(QObject *window)
{
    if (m_window == window)
        return;
    disconnect(m_frames);
    m_window = nullptr;
    if (auto *quickWindow = qobject_cast<QQuickWindow *>(window)) {
        m_window = window;
        m_frames = connect(quickWindow, &QQuickWindow::afterAnimating, this, &Oscillator::afterAnimating);
    } else if (window) {
        qmlWarning(this) << "window is not a QQuickWindow; writing on every clock tick";
    }
    emit windowChanged();
}

void Oscillator::restart()
{
    m_time = 0;
    if (m_running) {
        m_clock.start();
        m_prevTickNs = m_clock.nsecsElapsed();
    }
    write();
}

qreal Oscillator::valueAt(qreal t) const
{
    const qreal w = (1 + std::sin(m_speed * t + m_phase)) / 2;
    const qreal mod = m_depth == 0 ? 1 : 1 - m_depth + m_depth * (1 + std::sin(m_modSpeed * t + m_modPhase)) / 2;
    return m_from + (m_to - m_from) * w * mod;
}

void Oscillator::write()
{
    if (!m_ready || !m_enabled || !m_prop.isValid())
        return;
    m_prop.write(valueAt(m_time));
}

// One tick of the animation clock, timed by the wall clock between ticks
// like FrameAnimation's frameTime. With a window the write waits for its
// next frame; without one it happens now.
void Oscillator::tick()
{
    if (!m_running)
        return;
    const qint64 now = m_clock.nsecsElapsed();
    m_time += qreal(now - m_prevTickNs) / 1000000000.0;
    m_prevTickNs = now;
    if (m_window)
        m_pending = true;
    else
        write();
}

// Emitted by the window once the clock has advanced for its frame.
void Oscillator::afterAnimating()
{
    if (!m_pending)
        return;
    m_pending = false;
    write();
}
