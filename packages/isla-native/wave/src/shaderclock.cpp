// ShaderClock: the window and screen it follows, its WindowClock wakes or frames, and the time write.
#include "shaderclock.h"

#include <QtGui/qscreen.h>
#include <QtQml/qqmlinfo.h>
#include <QtQuick/qquickitem.h>
#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <cmath>

namespace {

// Never more than a quarter second at once: a stall (a suspend, a busy GUI
// thread) costs a pause, never a jump.
constexpr qreal maxStep = 0.25;

} // namespace

ShaderClock::ShaderClock(QObject *parent) : QObject(parent) {}

ShaderClock::~ShaderClock()
{
    stop();
    if (m_window)
        m_window->removeEventFilter(this);
}

void ShaderClock::componentComplete()
{
    m_ready = true;
    bind();
}

void ShaderClock::setTarget(QQuickItem *target)
{
    if (m_target == target)
        return;
    disconnect(m_windowChanged);
    m_target = target;
    if (target)
        m_windowChanged = connect(target, &QQuickItem::windowChanged, this, &ShaderClock::setWindow);
    emit targetChanged();
    setWindow(target ? target->window() : nullptr);
    bind();
}

void ShaderClock::setProperty(const QString &property)
{
    if (m_property == property)
        return;
    m_property = property;
    emit propertyChanged();
    bind();
}

void ShaderClock::setRunning(bool running)
{
    if (m_running == running)
        return;
    m_running = running;
    emit runningChanged();
    refresh();
}

void ShaderClock::setRate(qreal rate)
{
    rate = std::max<qreal>(0, rate);
    if (m_rate == rate)
        return;
    m_rate = rate;
    emit rateChanged();
    if (m_active) {
        stop();
        start();
    }
}

void ShaderClock::setSpeed(qreal speed)
{
    speed = std::max<qreal>(0, speed);
    if (m_speed == speed)
        return;
    m_speed = speed;
    emit speedChanged();
}

void ShaderClock::reset()
{
    m_time = 0;
    write();
}

// Resolves the target's property once; every step writes straight to it.
void ShaderClock::bind()
{
    if (!m_ready)
        return;
    m_prop = QQmlProperty();
    if (m_target && !m_property.isEmpty()) {
        m_prop = QQmlProperty(m_target, m_property);
        if (!m_prop.isValid() || !m_prop.isWritable()) {
            qmlWarning(this) << "no writable property \"" << m_property << "\" on its target";
            m_prop = QQmlProperty();
        }
    }
    write();
    refresh();
}

void ShaderClock::setWindow(QQuickWindow *window)
{
    if (m_window == window)
        return;
    if (m_active) {
        m_active = false;
        stop();
    }
    if (m_window)
        m_window->removeEventFilter(this);
    disconnect(m_screenChanged);
    m_window = window;
    m_clock = WindowClock::of(window);
    if (window) {
        window->installEventFilter(this);
        m_screenChanged = connect(window, &QWindow::screenChanged, this, &ShaderClock::setScreen);
    }
    setScreen(window ? window->screen() : nullptr);
    setExposed(window && window->isExposed());
    refresh();
}

void ShaderClock::setScreen(QScreen *screen)
{
    disconnect(m_rateChanged);
    m_screen = screen;
    if (screen)
        m_rateChanged = connect(screen, &QScreen::refreshRateChanged, this, [this](qreal) { setScreen(m_screen); });
    const qreal hz = screen && screen->refreshRate() >= 1 ? screen->refreshRate() : 60;
    if (hz == m_hz)
        return;
    m_hz = hz;
    if (m_active) {
        stop();
        start();
    }
}

void ShaderClock::setExposed(bool exposed)
{
    if (m_exposed == exposed)
        return;
    m_exposed = exposed;
    emit exposedChanged();
    refresh();
}

// QGuiApplication sets the window's exposed flag before it sends the
// event, so isExposed() is already the new state here.
bool ShaderClock::eventFilter(QObject *watched, QEvent *event)
{
    if (watched == m_window && event->type() == QEvent::Expose)
        setExposed(m_window->isExposed());
    return QObject::eventFilter(watched, event);
}

void ShaderClock::refresh()
{
    const bool active = m_ready && m_running && m_exposed && m_clock && m_prop.isValid();
    if (active == m_active)
        return;
    m_active = active;
    if (active)
        start();
    else
        stop();
}

void ShaderClock::start()
{
    const qint64 t = WindowClock::now();
    m_lastNs = t;
    m_display = m_rate <= 0 || m_rate >= m_hz;
    if (m_display) {
        m_periodNs = qint64(1e9 / m_hz);
        m_snapped = true;
        m_clock->add(this);
    } else {
        // A whole number of refreshes when that lands within 5% of the
        // rate asked (30 on 155 Hz: every 5th, 31 fps), else the rate
        // itself (24 or 60 on 155 Hz), whose frames then fall on uneven
        // refreshes.
        const qint64 every = std::max<qint64>(1, std::llround(m_hz / m_rate));
        const qreal snapped = m_hz / qreal(every);
        m_snapped = std::abs(snapped - m_rate) <= m_rate * 0.05;
        m_periodNs = m_snapped ? qint64(1e9 * qreal(every) / m_hz) : qint64(1e9 / m_rate);
        m_deadlineNs = t + m_periodNs;
        m_clock->wake(this, m_deadlineNs);
    }
    const qreal fps = 1e9 / qreal(m_periodNs);
    if (!qFuzzyCompare(fps, m_fps)) {
        m_fps = fps;
        emit fpsChanged();
    }
}

void ShaderClock::stop()
{
    if (m_clock) {
        m_clock->remove(this);
        m_clock->cancelWake(this);
    }
    if (m_fps != 0) {
        m_fps = 0;
        emit fpsChanged();
    }
}

// A step: on a wake (between frames, the write asks for one frame) or on
// a frame of the window (the display's rate, the write lands in it). Then the next
// wake one period after the last deadline; a late one (the GUI thread was
// busy past a whole period) starts the cadence again from now.
void ShaderClock::frame(qint64 t)
{
    if (!m_active)
        return;
    // The time since the last step: on a snapped cadence rounded to whole
    // refreshes, so even frames get even values; on an uneven one (24 or
    // 60 fps on 155 Hz) as it is, so the motion follows the frames' own
    // times when their gaps vary.
    const qreal elapsed = qreal(t - m_lastNs) / 1e9;
    const qreal step = m_snapped ? std::max<qreal>(1, std::round(elapsed * m_hz)) / m_hz : elapsed;
    m_lastNs = t;
    m_time += std::min(step, maxStep) * m_speed;
    write();
    if (m_display)
        return;
    m_deadlineNs += m_periodNs;
    if (m_deadlineNs <= t)
        m_deadlineNs = t + m_periodNs;
    m_clock->wake(this, m_deadlineNs);
}

void ShaderClock::write()
{
    if (m_ready && m_prop.isValid())
        m_prop.write(m_time);
}
