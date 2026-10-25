// WindowClock: the per-window frame hook, its clients and the next frame request, and the wakes between frames.
#include "windowclock.h"

#include <QtCore/qelapsedtimer.h>
#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <limits>

WindowClock::WindowClock(QQuickWindow *window) : QObject(window), m_window(window)
{
    m_wakeTimer.setSingleShot(true);
    m_wakeTimer.setTimerType(Qt::PreciseTimer);
    connect(&m_wakeTimer, &QTimer::timeout, this, &WindowClock::wakeDue);
}

WindowClock *WindowClock::of(QQuickWindow *window)
{
    if (!window)
        return nullptr;
    if (auto *clock = window->findChild<WindowClock *>(QString(), Qt::FindDirectChildrenOnly))
        return clock;
    return new WindowClock(window);
}

qint64 WindowClock::now()
{
    static QElapsedTimer timer;
    if (!timer.isValid())
        timer.start();
    return timer.nsecsElapsed();
}

void WindowClock::add(FrameClient *client)
{
    if (m_clients.contains(client))
        return;
    m_clients.append(client);
    if (m_clients.size() == 1 && m_window) {
        m_frames = connect(m_window, &QQuickWindow::afterAnimating, this, &WindowClock::step);
        m_window->requestUpdate();
    }
}

void WindowClock::remove(FrameClient *client)
{
    m_clients.removeAll(client);
    if (m_clients.isEmpty())
        disconnect(m_frames);
}

// A copy: a client may attach or detach itself (or another) from frame().
void WindowClock::step()
{
    const qint64 t = now();
    const QList<FrameClient *> clients = m_clients;
    for (FrameClient *client : clients) {
        if (m_clients.contains(client))
            client->frame(t);
    }
    if (!m_clients.isEmpty() && m_window)
        m_window->requestUpdate();
}

void WindowClock::wake(FrameClient *client, qint64 atNs)
{
    m_wakes.insert(client, atNs);
    armWakes();
}

void WindowClock::cancelWake(FrameClient *client)
{
    m_wakes.remove(client);
    armWakes();
}

// The timer for the earliest wake, rounded to the nearest ms.
void WindowClock::armWakes()
{
    if (m_wakes.isEmpty()) {
        m_wakeTimer.stop();
        return;
    }
    qint64 next = std::numeric_limits<qint64>::max();
    for (const qint64 at : std::as_const(m_wakes))
        next = std::min(next, at);
    m_wakeTimer.start(int(std::max<qint64>(0, next - now() + 500000) / 1000000));
}

// Every client whose time came, each once; one may ask again from frame().
void WindowClock::wakeDue()
{
    const qint64 t = now();
    QList<FrameClient *> due;
    for (auto it = m_wakes.begin(); it != m_wakes.end();) {
        if (it.value() <= t + 500000) {
            due.append(it.key());
            it = m_wakes.erase(it);
        } else {
            ++it;
        }
    }
    for (FrameClient *client : std::as_const(due))
        client->frame(t);
    armWakes();
}
