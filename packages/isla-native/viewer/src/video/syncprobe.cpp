// SyncProbe: pairs each beep's estimated output time with its second's flash and logs the offset (dev only).
#include "syncprobe.h"

#include <QtCore/qdebug.h>
#include <QtCore/qelapsedtimer.h>

#include <cstdint>
#include <cstdlib>
#include <cstring>

namespace {

// A beep starts after at least 100 ms of silence, above about -24 dBFS
// (FFmpeg's sine source peaks at 1/8 of full scale).
constexpr qint64 kBytesPerSecond = 48000 * 4;
constexpr qint64 kQuietFrames = 4800;
constexpr int kLoud = 2000;
constexpr qint64 kWindowNs = 500000000;

qint64 nowNs()
{
    static QElapsedTimer clock = [] {
        QElapsedTimer t;
        t.start();
        return t;
    }();
    return clock.nsecsElapsed();
}

} // namespace

bool SyncProbe::enabled()
{
    static const bool on = qgetenv("ISLA_VIEWER_SYNC_PROBE") == "1";
    return on;
}

void SyncProbe::reset()
{
    m_flashes.clear();
    m_onsets.clear();
    m_lastSecond = -1;
    m_quietFrames = 0;
}

void SyncProbe::frame(qint64 mediaUs)
{
    const qint64 second = mediaUs / 1000000;
    if (second == m_lastSecond)
        return;
    m_lastSecond = second;
    m_flashes.emplace_back(second, nowNs());
    pair();
}

void SyncProbe::audio(const char *data, qsizetype bytes, qint64 aheadBytes)
{
    const qint64 at = nowNs();
    for (qsizetype i = 0; i + 4 <= bytes; i += 4) {
        int16_t left;
        std::memcpy(&left, data + i, sizeof left);
        if (std::abs(int(left)) < kLoud) {
            m_quietFrames++;
            continue;
        }
        if (m_quietFrames >= kQuietFrames)
            m_onsets.push_back(at + (aheadBytes + i) * 1000000000 / kBytesPerSecond);
        m_quietFrames = 0;
    }
    pair();
}

// The oldest beep against the flashes within half a second of it; a beep
// or a flash with nothing left to meet it is dropped.
void SyncProbe::pair()
{
    while (!m_onsets.empty() && !m_flashes.empty()) {
        const qint64 onset = m_onsets.front();
        const auto &flash = m_flashes.front();
        const qint64 gap = onset - flash.second;
        if (gap > kWindowNs) {
            m_flashes.pop_front();
            continue;
        }
        if (gap < -kWindowNs) {
            m_onsets.pop_front();
            continue;
        }
        qInfo().noquote() << QStringLiteral("isla: sync probe: second %1, sound %2 ms after the picture")
                                 .arg(flash.first)
                                 .arg(double(gap) / 1e6, 0, 'f', 1);
        m_onsets.pop_front();
        m_flashes.pop_front();
    }
    while (m_flashes.size() > 8)
        m_flashes.pop_front();
    while (m_onsets.size() > 8)
        m_onsets.pop_front();
}
