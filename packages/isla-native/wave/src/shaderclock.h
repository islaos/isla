// ShaderClock: a ShaderEffect's time, stepped by its window's WindowClock at 24, 30 or 60 fps or the display's rate, waking only that window.
#pragma once

#include "windowclock.h"

#include <QtCore/qpointer.h>
#include <QtQml/qqml.h>
#include <QtQml/qqmlparserstatus.h>
#include <QtQml/qqmlproperty.h>
#include <QtQuick/qquickitem.h>

class QQuickWindow;
class QScreen;

// Writes seconds into `target`'s `property` (default "time") while
// `running`, the target's window is exposed and the target has a window,
// through that window's WindowClock (never Qt's animation timer).
//
// `rate` is the steps per second asked (default 30). When a whole number
// of refreshes lands within 5% of it, the clock steps on that cadence:
// round(hz / round(hz / 30)) is 31 on 155 Hz (every 5th refresh) and 30 on
// 240 Hz (every 8th), and each step adds the time since the last rounded
// to whole refreshes, so the values move by an even k / hz. Otherwise (24
// or 60 fps on 155 Hz, 24 on 240) it steps at the rate itself, the frames
// fall on uneven refreshes, and each step adds the time that really
// passed, so the motion keeps its speed when the gaps vary. Each step is
// a WindowClock wake: the write happens between frames, and dirtying the
// item asks its window for one frame; nothing is asked between steps. (A
// write inside a frame, on afterAnimating, would dirty the item once more
// and cost a second, empty frame per step.) A rate of 0, or one at or
// above the display's, attaches to the clock's frames instead: every
// frame of the window steps it and asks for the next.
//
// A Wayland window that gets no frame callbacks for 100 ms (a monitor
// off, a fullscreen game scanned out) is unexposed by Qt; the clock stops
// until it is exposed again (`exposed`). `fps` is the rate it steps at
// now, 0 while it does not. `speed` (default 1) scales each step, never
// the time already passed, so a change keeps the picture where it is and
// only its pace moves.
class ShaderClock : public QObject, public QQmlParserStatus, public FrameClient
{
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT

    Q_PROPERTY(QQuickItem *target READ target WRITE setTarget NOTIFY targetChanged)
    Q_PROPERTY(QString property READ property WRITE setProperty NOTIFY propertyChanged)
    Q_PROPERTY(bool running READ running WRITE setRunning NOTIFY runningChanged)
    Q_PROPERTY(qreal rate READ rate WRITE setRate NOTIFY rateChanged)
    Q_PROPERTY(qreal speed READ speed WRITE setSpeed NOTIFY speedChanged)
    Q_PROPERTY(qreal fps READ fps NOTIFY fpsChanged)
    Q_PROPERTY(bool exposed READ exposed NOTIFY exposedChanged)

public:
    explicit ShaderClock(QObject *parent = nullptr);
    ~ShaderClock() override;

    QQuickItem *target() const { return m_target; }
    void setTarget(QQuickItem *target);
    QString property() const { return m_property; }
    void setProperty(const QString &property);
    bool running() const { return m_running; }
    void setRunning(bool running);
    qreal rate() const { return m_rate; }
    void setRate(qreal rate);
    qreal speed() const { return m_speed; }
    void setSpeed(qreal speed);
    qreal fps() const { return m_fps; }
    bool exposed() const { return m_exposed; }

    // Time back to 0, written at once.
    Q_INVOKABLE void reset();

    void classBegin() override {}
    void componentComplete() override;
    void frame(qint64 nowNs) override;

signals:
    void targetChanged();
    void propertyChanged();
    void runningChanged();
    void rateChanged();
    void speedChanged();
    void fpsChanged();
    void exposedChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void bind();
    void setWindow(QQuickWindow *window);
    void setScreen(QScreen *screen);
    void setExposed(bool exposed);
    void refresh();
    void start();
    void stop();
    void write();

    QPointer<QQuickItem> m_target;
    QPointer<QQuickWindow> m_window;
    QPointer<WindowClock> m_clock;
    QPointer<QScreen> m_screen;
    QMetaObject::Connection m_windowChanged;
    QMetaObject::Connection m_screenChanged;
    QMetaObject::Connection m_rateChanged;
    QString m_property = QStringLiteral("time");
    QQmlProperty m_prop;
    qreal m_hz = 60;
    qreal m_fps = 0;
    qreal m_time = 0;
    qint64 m_lastNs = 0;
    qint64 m_deadlineNs = 0;
    qint64 m_periodNs = 0;
    bool m_running = false;
    qreal m_rate = 30;
    qreal m_speed = 1;
    bool m_display = false;
    bool m_snapped = true;
    bool m_exposed = false;
    bool m_active = false;
    bool m_ready = false;
};
