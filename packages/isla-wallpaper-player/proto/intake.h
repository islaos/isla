// Intake: Isla's side of a conversation with the player, which packets it may send and when (one Buffers, memfd only after a Fallback, fenced dmabuf frames, a frame rate cap), pure and fuzzed.
#pragma once

#include <cstdint>

#include "wallproto.h"

namespace wallproto {

enum class Verdict { Accept, Drop, Malformed };

// Frames a second at most twice the video's rate (60 when unknown), plus a
// little slack, over a one second window: a player sending faster is
// flooding Isla's GUI thread.
class RateLimit
{
public:
    void setFpsMilli(uint32_t fpsMilli) { m_fpsMilli = fpsMilli; }
    bool allow(int64_t nowNs);

private:
    uint32_t m_fpsMilli = 0;
    int64_t m_windowStart = 0;
    uint32_t m_inWindow = 0;
};

// Play mode, after Isla's Open (size `width` x `height`). Checked packets
// only (checkForIsla first). Order: Ready once, then exactly one dmabuf
// Buffers of kPool; a memfd Buffers only once after Isla's Fallback, of
// kPool with a stride of width * 4; every dmabuf Frame carries its
// sync_file, a memfd Frame none; dmabuf Frames after the Fallback, until
// the memfd's Buffers, are dropped.
class PlayIntake
{
public:
    PlayIntake(uint32_t width, uint32_t height) : m_width(width), m_height(height) {}

    void fallbackSent() { m_fallback = true; }
    Verdict ready(const Packet &p);
    Verdict buffers(const Packet &p);
    Verdict frame(const Packet &p, bool fenced, int64_t nowNs);
    bool memfd() const { return m_memfd; }

private:
    uint32_t m_width, m_height;
    bool m_ready = false, m_dmabuf = false, m_memfd = false, m_fallback = false;
    RateLimit m_rate;
};

// Preview and Still: one memfd Buffers of 1 to `maxSlots` slots (exactly
// `maxSlots` when `exact`), rows of width * 4 rounded up to 64 bytes, then
// unfenced Frames of its slots at a capped rate.
class SoftIntake
{
public:
    SoftIntake(uint32_t width, uint32_t height, uint32_t maxSlots, bool exact)
        : m_width(width), m_height(height), m_maxSlots(maxSlots), m_exact(exact)
    {
    }

    Verdict ready(const Packet &p);
    Verdict buffers(const Packet &p);
    Verdict frame(const Packet &p, bool fenced, int64_t nowNs);

private:
    uint32_t m_width, m_height, m_maxSlots;
    bool m_exact;
    bool m_ready = false;
    uint32_t m_count = 0;
    RateLimit m_rate;
};

} // namespace wallproto
