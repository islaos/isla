// InkLatency: how long a pointer event takes to reach the screen while drawing, from its arrival (and from the compositor's timestamp) to the swap of the frame that drew it.
#pragma once

#include <QtCore/qmetaobject.h>
#include <QtCore/qvariant.h>

#include <cstdint>
#include <mutex>
#include <vector>

class QObject;
class QQuickWindow;

// Off unless measuring (the dev hook `isladevannotate`): no connection,
// no work. On, every pointer event that changed the drawing is stamped as
// it arrives (`input`, GUI thread); the scene graph sync that picks the
// change up moves those stamps into the frame (`synced`, render thread,
// the GUI thread blocked); the frame's swap closes them (`swapped`,
// render thread). The compositor's event time is the wl_pointer time in
// CLOCK_MONOTONIC milliseconds, so the second figure includes delivery to
// the client; a time that does not look like one is left out.
class InkLatency
{
public:
    ~InkLatency();

    void start(QQuickWindow *window, QObject *context);
    void stop();
    bool running() const { return m_window != nullptr; }
    void input(quint64 eventMs);
    void synced();
    // Medians, 95th percentiles and maxima in ms since the last take.
    QVariantMap take();

private:
    struct Stamp
    {
        int64_t arrivalNs;
        quint64 eventMs;
    };

    void swapped();

    QQuickWindow *m_window = nullptr;
    QMetaObject::Connection m_connection;
    std::mutex m_lock;
    std::vector<Stamp> m_pending;
    std::vector<Stamp> m_frame;
    std::vector<double> m_arrival;
    std::vector<double> m_event;
    int m_frames = 0;
};
