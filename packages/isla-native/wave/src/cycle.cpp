// Cycle: the keyframe track, its curves, its start, pause and stop, and the write on each frame.
#include "cycle.h"

#include <QtQml/qjsvalue.h>
#include <QtQml/qqmlinfo.h>
#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <cmath>

Cycle::Cycle(QObject *parent) : QObject(parent) {}

Cycle::~Cycle()
{
    detach();
}

void Cycle::componentComplete()
{
    m_ready = true;
    build();
    bind();
    if (m_running) {
        m_startNs = WindowClock::now();
        attach();
        writeAt(m_startNs);
    } else if (m_rest.isValid()) {
        writeValue(m_rest);
    }
}

void Cycle::setTarget(QObject *target)
{
    if (m_target == target)
        return;
    m_target = target;
    emit changed();
    bind();
}

void Cycle::setProperty(const QString &property)
{
    if (m_property == property)
        return;
    m_property = property;
    emit changed();
    bind();
}

void Cycle::setWindow(QObject *window)
{
    auto *quickWindow = qobject_cast<QQuickWindow *>(window);
    if (m_window == quickWindow)
        return;
    detach();
    m_window = quickWindow;
    emit changed();
    attach();
}

void Cycle::setKeys(const QList<qreal> &keys)
{
    m_keys = keys;
    emit changed();
    build();
}

void Cycle::setDurations(const QList<int> &durations)
{
    m_durations = durations;
    emit changed();
    build();
}

void Cycle::setEasings(const QVariantList &easings)
{
    m_easings = easings;
    emit changed();
    build();
}

void Cycle::setOffset(int offset)
{
    if (m_offset == offset)
        return;
    m_offset = offset;
    emit changed();
}

// Stopped, the new rest value shows at once.
void Cycle::setRest(const QVariant &rest)
{
    m_rest = rest;
    emit changed();
    if (m_ready && !m_running && m_rest.isValid())
        writeValue(m_rest);
}

// Starts over from the cycle's start; stopped, the rest value.
void Cycle::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
    if (!m_ready)
        return;
    if (running) {
        m_startNs = WindowClock::now();
        m_pausedNs = m_startNs;
        attach();
        writeAt(m_startNs);
    } else {
        detach();
        if (m_rest.isValid())
            writeValue(m_rest);
    }
}

// Paused, the clock holds: resuming shifts the start by the pause.
void Cycle::setPaused(bool paused)
{
    if (m_paused == paused)
        return;
    m_paused = paused;
    emit pausedChanged();
    if (paused) {
        m_pausedNs = WindowClock::now();
        detach();
    } else {
        m_startNs += WindowClock::now() - m_pausedNs;
        attach();
    }
}

void Cycle::bind()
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
    }
}

// One segment's curve: an Easing type, a bezier spline (easing.bezierCurve's
// list of control and end points), or linear.
static QEasingCurve curveFor(QVariant e)
{
    if (e.metaType() == QMetaType::fromType<QJSValue>())
        e = e.value<QJSValue>().toVariant();
    // A number is an Easing type; any sequence (a JS array, a list<real>
    // property as QList<double>) is a bezier spline.
    const bool number
        = e.typeId() == QMetaType::Int || e.typeId() == QMetaType::Double || e.typeId() == QMetaType::LongLong;
    if (!e.isValid() || number || !e.canConvert<QVariantList>())
        return QEasingCurve(e.isValid() ? QEasingCurve::Type(e.toInt()) : QEasingCurve::Linear);
    const QVariantList p = e.toList();
    QEasingCurve curve(QEasingCurve::BezierSpline);
    for (qsizetype j = 0; j + 5 < p.size(); j += 6)
        curve.addCubicBezierSegment(QPointF(p[j].toReal(), p[j + 1].toReal()),
                                    QPointF(p[j + 2].toReal(), p[j + 3].toReal()),
                                    QPointF(p[j + 4].toReal(), p[j + 5].toReal()));
    return curve;
}

void Cycle::build()
{
    m_curves.clear();
    m_valid = !m_durations.isEmpty() && m_keys.size() == m_durations.size() + 1
              && (m_easings.isEmpty() || m_easings.size() == m_durations.size());
    if (!m_valid) {
        if (m_ready)
            qmlWarning(this) << "needs one more key than durations, and one easing per duration";
        return;
    }
    for (qsizetype i = 0; i < m_durations.size(); ++i)
        m_curves.append(curveFor(m_easings.isEmpty() ? QVariant() : m_easings.at(i)));
}

qreal Cycle::total() const
{
    qreal sum = 0;
    for (int duration : m_durations)
        sum += duration;
    return sum;
}

qreal Cycle::valueAt(qreal ms) const
{
    if (!m_valid)
        return 0;
    qreal start = 0;
    for (qsizetype i = 0; i < m_durations.size(); ++i) {
        const qreal duration = m_durations.at(i);
        if (ms < start + duration || i == m_durations.size() - 1) {
            const qreal p = duration > 0 ? std::clamp((ms - start) / duration, 0.0, 1.0) : 1.0;
            return m_keys.at(i) + (m_keys.at(i + 1) - m_keys.at(i)) * m_curves.at(i).valueForProgress(p);
        }
        start += duration;
    }
    return m_keys.last();
}

void Cycle::writeAt(qint64 nowNs)
{
    if (!m_valid)
        return;
    const qreal cycle = total();
    qreal ms = qreal(nowNs - m_startNs) / 1e6 - m_delay;
    ms = ms < 0 ? m_offset : m_offset + ms;
    if (m_loops && cycle > 0)
        ms = std::fmod(ms, cycle);
    writeValue(valueAt(ms));
    // Played through once: the last key stays, and its window sleeps.
    if (!m_loops && ms >= cycle)
        detach();
}

void Cycle::writeValue(const QVariant &value)
{
    if (m_prop.isValid())
        m_prop.write(value);
}

void Cycle::frame(qint64 nowNs)
{
    writeAt(nowNs);
}

void Cycle::attach()
{
    if (!m_ready || !m_running || m_paused || !m_window)
        return;
    m_clock = WindowClock::of(qobject_cast<QQuickWindow *>(m_window));
    if (m_clock)
        m_clock->add(this);
}

void Cycle::detach()
{
    if (m_clock)
        m_clock->remove(this);
    m_clock = nullptr;
}
