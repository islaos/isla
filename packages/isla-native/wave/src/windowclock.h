// WindowClock: one window's frames as a clock, for motion that must wake only the window it draws in.
#pragma once

#include <QtCore/qlist.h>
#include <QtCore/qobject.h>
#include <QtCore/qhash.h>
#include <QtCore/qpointer.h>
#include <QtCore/qtimer.h>

class QQuickWindow;

// What a WindowClock steps: frame() runs once per frame of the window, on
// the GUI thread, before the frame is synchronized, with the time in ns.
class FrameClient
{
public:
    virtual ~FrameClient() = default;
    virtual void frame(qint64 nowNs) = 0;
};

// Steps its clients on its window's afterAnimating (emitted on every
// polishAndSync) and asks that window, and only it, for the next frame
// while any client is attached. Unlike a QAbstractAnimation it never
// registers with Qt's animation timer: with the threaded render loop and
// the simple animation driver, any running animation there makes every
// exposed window render each of its frames (docs/qt.md, "The animation
// driver"). One clock per window, a child of it.
//
// wake() is for motion slower than the window: the client's frame() runs
// once, at `atNs` on a precise timer, outside any frame. Its writes dirty
// its items, which ask this window, and only it, for one frame; nothing
// is asked between wakes (a shader wallpaper at about 30 fps on a 155 or
// 240 Hz monitor). A client wakes again only if it asks again.
class WindowClock : public QObject
{
    Q_OBJECT

public:
    static WindowClock *of(QQuickWindow *window);
    // Monotonic ns, the time base of every clock.
    static qint64 now();

    void add(FrameClient *client);
    void remove(FrameClient *client);
    void wake(FrameClient *client, qint64 atNs);
    void cancelWake(FrameClient *client);

private:
    explicit WindowClock(QQuickWindow *window);
    void step();
    void wakeDue();
    void armWakes();

    QPointer<QQuickWindow> m_window;
    QMetaObject::Connection m_frames;
    QList<FrameClient *> m_clients;
    QHash<FrameClient *, qint64> m_wakes;
    QTimer m_wakeTimer;
};
