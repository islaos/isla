// FrameTween: the start from the current value, the eased write on each frame, and the end.
#include "frametween.h"

#include <QtQml/qqmlinfo.h>
#include <QtQuick/qquickwindow.h>

#include <algorithm>

FrameTween::FrameTween(QObject *parent) : QObject(parent) {}

FrameTween::~FrameTween()
{
    detach();
}

void FrameTween::componentComplete()
{
    m_ready = true;
    bind();
    write(m_to);
}

void FrameTween::setTarget(QObject *target)
{
    if (m_target == target)
        return;
    m_target = target;
    emit targetChanged();
    bind();
}

void FrameTween::setProperty(const QString &property)
{
    if (m_property == property)
        return;
    m_property = property;
    emit targetChanged();
    bind();
}

void FrameTween::bind()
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

void FrameTween::setEasing(int easing)
{
    if (int(m_curve.type()) == easing)
        return;
    m_curve = QEasingCurve(QEasingCurve::Type(easing));
    emit paramsChanged();
}

// From wherever the property is now, over the whole duration.
void FrameTween::setTo(qreal to)
{
    if (m_to == to)
        return;
    m_to = to;
    emit toChanged();
    if (!m_ready)
        return;
    if (m_duration <= 0 || !m_prop.isValid()) {
        finish();
        return;
    }
    m_from = m_prop.read().toReal();
    m_startNs = WindowClock::now();
    setRunning(true);
}

// A window that goes takes the tween with it: the property lands on `to`,
// as nothing shows the way there. Its QPointer is already empty when
// `destroyed` comes.
void FrameTween::setWindow(QObject *window)
{
    auto *quickWindow = qobject_cast<QQuickWindow *>(window);
    if (m_window == quickWindow)
        return;
    detach();
    if (m_window)
        disconnect(m_window, &QObject::destroyed, this, nullptr);
    m_window = quickWindow;
    if (m_window)
        connect(m_window, &QObject::destroyed, this, &FrameTween::windowGone);
    emit windowChanged();
    if (m_window)
        attach();
    else
        restLater();
}

void FrameTween::windowGone()
{
    detach();
    restLater();
    emit windowChanged();
}

// Later, not inside the binding that took the window away: its write
// would come back into that binding (a binding loop).
void FrameTween::restLater()
{
    QMetaObject::invokeMethod(
        this,
        [this] {
            if (!m_window && m_running)
                finish();
        },
        Qt::QueuedConnection);
}

qreal FrameTween::valueAt(qreal from, qreal ms) const
{
    const qreal p = m_duration > 0 ? std::clamp(ms / m_duration, 0.0, 1.0) : 1.0;
    return from + (m_to - from) * m_curve.valueForProgress(p);
}

void FrameTween::frame(qint64 nowNs)
{
    const qreal ms = qreal(nowNs - m_startNs) / 1e6;
    if (ms >= m_duration)
        finish();
    else
        write(valueAt(m_from, ms));
}

void FrameTween::write(qreal value)
{
    if (m_prop.isValid())
        m_prop.write(value);
}

void FrameTween::finish()
{
    setRunning(false);
    write(m_to);
}

void FrameTween::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
    if (running)
        attach();
    else
        detach();
}

void FrameTween::attach()
{
    if (!m_running || !m_window)
        return;
    m_clock = WindowClock::of(qobject_cast<QQuickWindow *>(m_window));
    if (m_clock)
        m_clock->add(this);
}

void FrameTween::detach()
{
    if (m_clock)
        m_clock->remove(this);
    m_clock = nullptr;
}
