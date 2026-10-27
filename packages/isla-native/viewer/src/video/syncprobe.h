// SyncProbe: dev only (ISLA_VIEWER_SYNC_PROBE=1), the real sound to picture offset of a test clip with a flash and a beep on every whole second.
#pragma once

#include <QtCore/qtypes.h>

#include <deque>

// The picture side: the wall time each whole second's first frame went to
// the render thread. The sound side: the wall time a beep's first loud
// sample will leave the sink (now plus what is queued ahead of it), found
// in the PCM as it passes, nothing else read. Each beep is paired with
// the nearest flash and logged: "isla: sync probe: second N, sound
// +X ms after the picture". PipeWire's own graph latency comes on top.
class SyncProbe
{
public:
    static bool enabled();

    void reset();
    void frame(qint64 mediaUs);
    // `data`: s16le stereo just read; `aheadBytes`: queued before it.
    void audio(const char *data, qsizetype bytes, qint64 aheadBytes);

private:
    void pair();

    std::deque<std::pair<qint64, qint64>> m_flashes; // second, wall ns
    std::deque<qint64> m_onsets;                     // wall ns
    qint64 m_lastSecond = -1;
    qint64 m_quietFrames = 0;
};
