// Oscillator: the wave, its start and stop on its window's clock, and the direct property write.
#include "oscillator.h"

#include <QtQml/qqmlinfo.h>
#include <QtQuick/qquickwindow.h>

#include <cmath>

Oscillator::Oscillator(QObject *parent) : QObject(parent) {}

Oscillator::~Oscillator()
{
    detach();
}

void Oscillator::componentComplete()
{
    m_ready = true;
    bind();
    if (m_running) {
        m_startNs = WindowClock::now();
        attach();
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

// A start counts from now; a stop keeps the time reached unless `resume`
// is off, which starts the next run over at 0.
void Oscillator::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
    if (!m_ready)
        return;
    if (m_running) {
        if (!m_resume) {
            m_time = 0;
            write();
        }
        m_base = m_time;
        m_startNs = WindowClock::now();
        attach();
    } else {
        detach();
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
    auto *quickWindow = qobject_cast<QQuickWindow *>(window);
    if (m_window == quickWindow)
        return;
    detach();
    m_window = quickWindow;
    emit windowChanged();
    attach();
}

void Oscillator::restart()
{
    m_time = 0;
    m_base = 0;
    m_startNs = WindowClock::now();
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

void Oscillator::frame(qint64 nowNs)
{
    m_time = m_base + qreal(nowNs - m_startNs) / 1e9;
    write();
}

void Oscillator::attach()
{
    if (!m_ready || !m_running || !m_window)
        return;
    m_clock = WindowClock::of(qobject_cast<QQuickWindow *>(m_window));
    if (m_clock)
        m_clock->add(this);
}

void Oscillator::detach()
{
    if (m_clock)
        m_clock->remove(this);
    m_clock = nullptr;
}
