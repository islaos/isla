// Cap30: which frames to skip so at most about 30 a second are shown, from mpv's display times.
#pragma once

#include <cstdint>

namespace player {

class Cap30
{
public:
    // Whether the frame due at `targetNs` (mpv's display time, 0 when it
    // has none) comes too soon after the last one shown. 60 fps becomes
    // an even 30; 30 fps or less is never touched.
    bool skip(int64_t targetNs)
    {
        if (targetNs <= 0)
            return false;
        if (m_lastNs > 0 && targetNs > m_lastNs && targetNs - m_lastNs < kMinGapNs)
            return true;
        m_lastNs = targetNs;
        return false;
    }

private:
    // A 30 fps frame's 33.3 ms less a margin for the clock's jitter.
    static constexpr int64_t kMinGapNs = 29000000;
    int64_t m_lastNs = 0;
};

} // namespace player
