// InkLatency: the stamps per pointer event and frame, and their percentiles.
#include "inklatency.h"

#include <QtQuick/qquickwindow.h>

#include <algorithm>
#include <chrono>

namespace {
int64_t nowNs()
{
    // steady_clock is CLOCK_MONOTONIC, the clock of the compositor's times.
    return std::chrono::duration_cast<std::chrono::nanoseconds>(std::chrono::steady_clock::now().time_since_epoch())
        .count();
}

void summary(QVariantMap &out, const QString &name, std::vector<double> values)
{
    out[name + QStringLiteral("Count")] = int(values.size());
    if (values.empty())
        return;
    std::sort(values.begin(), values.end());
    const auto at = [&values](double q) { return values[size_t(q * double(values.size() - 1) + 0.5)]; };
    out[name + QStringLiteral("Median")] = at(0.5);
    out[name + QStringLiteral("P95")] = at(0.95);
    out[name + QStringLiteral("Max")] = values.back();
}
} // namespace

InkLatency::~InkLatency()
{
    stop();
}

void InkLatency::start(QQuickWindow *window, QObject *context)
{
    stop();
    if (!window)
        return;
    m_window = window;
    m_connection = QObject::connect(window, &QQuickWindow::frameSwapped, context, [this] { swapped(); },
                                    Qt::DirectConnection);
}

void InkLatency::stop()
{
    QObject::disconnect(m_connection);
    m_window = nullptr;
    const std::lock_guard<std::mutex> hold(m_lock);
    m_pending.clear();
    m_frame.clear();
}

void InkLatency::input(quint64 eventMs)
{
    if (!m_window)
        return;
    const std::lock_guard<std::mutex> hold(m_lock);
    m_pending.push_back({nowNs(), eventMs});
}

void InkLatency::synced()
{
    if (!m_window)
        return;
    const std::lock_guard<std::mutex> hold(m_lock);
    m_frame.insert(m_frame.end(), m_pending.begin(), m_pending.end());
    m_pending.clear();
}

void InkLatency::swapped()
{
    const int64_t now = nowNs();
    const auto nowMs = quint32(now / 1000000);
    const std::lock_guard<std::mutex> hold(m_lock);
    if (m_frame.empty())
        return;
    ++m_frames;
    for (const Stamp &s : m_frame) {
        m_arrival.push_back(double(now - s.arrivalNs) / 1e6);
        // wl_pointer times are 32 bit milliseconds that wrap.
        const quint32 since = nowMs - quint32(s.eventMs);
        if (s.eventMs != 0 && since < 1000)
            m_event.push_back(double(since));
    }
    m_frame.clear();
}

QVariantMap InkLatency::take()
{
    std::vector<double> arrival;
    std::vector<double> event;
    int frames = 0;
    {
        const std::lock_guard<std::mutex> hold(m_lock);
        arrival.swap(m_arrival);
        event.swap(m_event);
        std::swap(frames, m_frames);
    }
    QVariantMap out;
    out[QStringLiteral("frames")] = frames;
    summary(out, QStringLiteral("arrival"), std::move(arrival));
    summary(out, QStringLiteral("event"), std::move(event));
    return out;
}
