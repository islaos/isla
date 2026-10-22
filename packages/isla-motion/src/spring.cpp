// NativeSpring: the closed form solution, the settle test and the per tick or per frame driving.
#include "spring.h"

#include <QtQml/qqmlcomponent.h>
#include <QtQml/qqmlinfo.h>
#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <cmath>

namespace {
// A stalled frame (compositor hiccup) must not fling the spring.
constexpr qreal maxStep = 1.0 / 30;
} // namespace

NativeSpring::NativeSpring(QObject *parent) : QObject(parent) {}

NativeSpring::~NativeSpring()
{
    m_job.stop();
}

void SpringClock::updateCurrentTime(int)
{
    m_spring->tick();
}

// Component.onCompleted, as the QML spring had it: a target set before it
// snaps, and the value starts on the target.
void NativeSpring::classBegin()
{
    QObject *attached = qmlAttachedPropertiesObject<QQmlComponent>(this);
    if (attached)
        connect(attached, SIGNAL(completed()), this, SLOT(completed()));
}

void NativeSpring::completed()
{
    setValue(m_target);
    m_ready = true;
}

void NativeSpring::setTarget(qreal target)
{
    if (m_target == target)
        return;
    m_target = target;
    emit targetChanged();
    if (m_ready && !m_follow && !m_snaps)
        setMoving(true);
    else
        snap();
}

void NativeSpring::setValue(qreal value)
{
    if (m_value == value)
        return;
    m_value = value;
    emit valueChanged();
}

void NativeSpring::setVelocity(qreal velocity)
{
    if (m_velocity == velocity)
        return;
    m_velocity = velocity;
    emit velocityChanged();
}

void NativeSpring::setResponse(qreal response)
{
    if (m_response == response)
        return;
    m_response = response;
    emit responseChanged();
}

void NativeSpring::setDampingFraction(qreal dampingFraction)
{
    if (m_dampingFraction == dampingFraction)
        return;
    m_dampingFraction = dampingFraction;
    emit dampingFractionChanged();
}

void NativeSpring::setEpsilon(qreal epsilon)
{
    if (m_epsilon == epsilon)
        return;
    m_epsilon = epsilon;
    emit epsilonChanged();
}

void NativeSpring::setFollow(bool follow)
{
    if (m_follow == follow)
        return;
    m_follow = follow;
    emit followChanged();
    if (m_follow)
        snap();
}

void NativeSpring::setSnaps(bool snaps)
{
    if (m_snaps == snaps)
        return;
    m_snaps = snaps;
    emit snapsChanged();
}

void NativeSpring::setWindow(QObject *window)
{
    if (m_window == window)
        return;
    disconnect(m_frames);
    if (m_window)
        disconnect(m_window, &QObject::destroyed, this, nullptr);
    m_window = window;
    if (auto *quickWindow = qobject_cast<QQuickWindow *>(window)) {
        m_frames = connect(quickWindow, &QQuickWindow::afterAnimating, this, &NativeSpring::afterAnimating);
        connect(window, &QObject::destroyed, this, [this] {
            m_window = nullptr;
            emit windowChanged();
        });
    } else if (window) {
        qmlWarning(this) << "window is not a QQuickWindow; stepping on every clock tick";
        m_window = nullptr;
    }
    emit windowChanged();
}

// Starts or stops the clock. FrameAnimation's running: a start measures the
// first tick from the moment it starts.
void NativeSpring::setMoving(bool moving)
{
    if (m_moving == moving)
        return;
    m_moving = moving;
    emit movingChanged();
    if (m_moving) {
        m_clock.start();
        m_prevTickNs = m_clock.nsecsElapsed();
        m_job.start();
    } else {
        m_job.stop();
    }
}

void NativeSpring::snap()
{
    setMoving(false);
    m_elapsed = 0;
    setVelocity(0);
    setValue(m_target);
}

// Moves the spring with its current velocity even if it sits on the target
// (a kick: the caller adds velocity first).
void NativeSpring::kick()
{
    setMoving(true);
}

void NativeSpring::step(qreal dt)
{
    const qreal d0 = m_value - m_target;
    const qreal v0 = m_velocity;
    const qreal w0 = 2 * M_PI / std::max(m_response, 0.01);
    const qreal z = m_dampingFraction;
    qreal d;
    qreal v;
    if (z < 1) {
        const qreal a = z * w0;
        const qreal wd = w0 * std::sqrt(1 - z * z);
        const qreal b = (v0 + a * d0) / wd;
        const qreal e = std::exp(-a * dt);
        const qreal c = std::cos(wd * dt);
        const qreal s = std::sin(wd * dt);
        d = e * (d0 * c + b * s);
        v = e * ((b * wd - a * d0) * c - (a * b + d0 * wd) * s);
    } else {
        const qreal k = v0 + w0 * d0;
        const qreal e = std::exp(-w0 * dt);
        d = (d0 + k * dt) * e;
        v = (k - w0 * (d0 + k * dt)) * e;
    }
    if (std::abs(d) < m_epsilon && std::abs(v) < m_epsilon * 20) {
        snap();
        return;
    }
    setVelocity(v);
    setValue(m_target + d);
}

// One tick of the animation clock, timed by the wall clock between ticks
// like FrameAnimation's frameTime. With a window the time adds up until it
// draws; without one the spring steps now.
void NativeSpring::tick()
{
    if (!m_moving)
        return;
    const qint64 now = m_clock.nsecsElapsed();
    const qreal frameTime = qreal(now - m_prevTickNs) / 1000000000.0;
    m_prevTickNs = now;
    if (m_window)
        m_elapsed += frameTime;
    else
        step(std::min(frameTime, maxStep));
}

// Emitted by the window once the clock has advanced for its frame.
void NativeSpring::afterAnimating()
{
    if (!m_moving || m_elapsed <= 0)
        return;
    step(std::min(m_elapsed, maxStep));
    m_elapsed = 0;
}
