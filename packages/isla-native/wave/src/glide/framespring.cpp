// FrameSpring: the closed form step, the settle test, and moving on one window's clock.
#include "framespring.h"

#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <cmath>

namespace {
// A stalled frame (compositor hiccup) must not fling the spring.
constexpr qreal maxStep = 1.0 / 30;
} // namespace

FrameSpring::FrameSpring(QObject *parent) : QObject(parent) {}

FrameSpring::~FrameSpring()
{
    detach();
}

// The value starts on the target, as NativeSpring's Component.onCompleted.
void FrameSpring::componentComplete()
{
    setValue(m_target);
    m_ready = true;
}

void FrameSpring::setTarget(qreal target)
{
    if (m_target == target)
        return;
    m_target = target;
    emit targetChanged();
    if (m_ready && !m_snaps && !m_follow)
        setMoving(true);
    else
        snap();
}

void FrameSpring::setFollow(bool follow)
{
    if (m_follow == follow)
        return;
    m_follow = follow;
    emit followChanged();
    if (m_follow)
        snap();
}

void FrameSpring::setValue(qreal value)
{
    if (m_value == value)
        return;
    m_value = value;
    emit valueChanged();
}

void FrameSpring::setVelocity(qreal velocity)
{
    if (m_velocity == velocity)
        return;
    m_velocity = velocity;
    emit velocityChanged();
}

// A window that goes (an overlay's, made anew each time it maps) takes
// the motion with it: the spring rests on its target, as nothing shows
// it. Its QPointer is already empty when `destroyed` comes.
void FrameSpring::setWindow(QObject *window)
{
    auto *quickWindow = qobject_cast<QQuickWindow *>(window);
    if (m_window == quickWindow)
        return;
    detach();
    if (m_window)
        disconnect(m_window, &QObject::destroyed, this, nullptr);
    m_window = quickWindow;
    if (m_window)
        connect(m_window, &QObject::destroyed, this, &FrameSpring::windowGone);
    emit windowChanged();
    if (m_window)
        attach();
    else
        restLater();
}

void FrameSpring::windowGone()
{
    detach();
    restLater();
    emit windowChanged();
}

// Later, not inside the binding that took the window away: its write
// would come back into that binding (a binding loop).
void FrameSpring::restLater()
{
    QMetaObject::invokeMethod(
        this,
        [this] {
            if (!m_window && m_moving)
                snap();
        },
        Qt::QueuedConnection);
}

// A start times its first step from now, however late the first frame.
void FrameSpring::setMoving(bool moving)
{
    if (m_moving == moving)
        return;
    m_moving = moving;
    emit movingChanged();
    if (moving) {
        m_prevNs = WindowClock::now();
        attach();
    } else {
        detach();
    }
}

void FrameSpring::snap()
{
    setMoving(false);
    setVelocity(0);
    setValue(m_target);
}

void FrameSpring::step(qreal dt)
{
    const qreal d0 = m_value - m_target;
    const qreal v0 = m_velocity;
    const qreal w0 = 2 * M_PI / std::max(m_response, 0.01);
    const qreal z = m_dampingFraction;
    qreal distance;
    qreal speed;
    if (z < 1) {
        const qreal a = z * w0;
        const qreal wd = w0 * std::sqrt(1 - z * z);
        const qreal b = (v0 + a * d0) / wd;
        const qreal e = std::exp(-a * dt);
        const qreal c = std::cos(wd * dt);
        const qreal s = std::sin(wd * dt);
        distance = e * (d0 * c + b * s);
        speed = e * ((b * wd - a * d0) * c - (a * b + d0 * wd) * s);
    } else {
        const qreal k = v0 + w0 * d0;
        const qreal e = std::exp(-w0 * dt);
        distance = (d0 + k * dt) * e;
        speed = (k - w0 * (d0 + k * dt)) * e;
    }
    if (std::abs(distance) < m_epsilon && std::abs(speed) < m_epsilon * 20) {
        snap();
        return;
    }
    setVelocity(speed);
    setValue(m_target + distance);
}

void FrameSpring::frame(qint64 nowNs)
{
    const qreal dt = qreal(nowNs - m_prevNs) / 1e9;
    m_prevNs = nowNs;
    if (dt > 0)
        step(std::min(dt, maxStep));
}

void FrameSpring::attach()
{
    if (!m_moving || !m_window)
        return;
    m_clock = WindowClock::of(qobject_cast<QQuickWindow *>(m_window));
    if (m_clock)
        m_clock->add(this);
}

void FrameSpring::detach()
{
    if (m_clock)
        m_clock->remove(this);
    m_clock = nullptr;
}
