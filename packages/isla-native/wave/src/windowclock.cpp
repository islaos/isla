// WindowClock: the per-window frame hook, its clients and the next frame request.
#include "windowclock.h"

#include <QtCore/qelapsedtimer.h>
#include <QtQuick/qquickwindow.h>

WindowClock::WindowClock(QQuickWindow *window) : QObject(window), m_window(window) {}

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
