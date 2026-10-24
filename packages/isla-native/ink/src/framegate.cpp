// FrameGate: counts a window's swapped frames for one wait, then lets go of its signal.
#include "framegate.h"

#include <QtQuick/qquickwindow.h>

#include <algorithm>

FrameGate::FrameGate(QObject *parent) : QObject(parent) {}

FrameGate::~FrameGate()
{
    cancel();
}

// An item not in a window yet (a Loader's item at its completion) starts
// counting once it is put in one.
void FrameGate::wait(int frames)
{
    cancel();
    if (!m_item)
        return;
    m_left = std::max(1, frames);
    if (QQuickWindow *window = m_item->window()) {
        follow(window);
        return;
    }
    m_connection = connect(m_item, &QQuickItem::windowChanged, this, [this](QQuickWindow *window) {
        if (!window)
            return;
        disconnect(m_connection);
        follow(window);
    });
}

void FrameGate::follow(QQuickWindow *window)
{
    m_connection = connect(window, &QQuickWindow::frameSwapped, this, &FrameGate::swapped, Qt::QueuedConnection);
    window->update();
}

void FrameGate::cancel()
{
    disconnect(m_connection);
    m_left = 0;
}

void FrameGate::swapped()
{
    if (m_left <= 0)
        return;
    if (--m_left > 0) {
        if (QQuickWindow *window = m_item ? m_item->window() : nullptr)
            window->update();
        return;
    }
    cancel();
    emit passed();
}
