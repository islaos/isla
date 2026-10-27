// Intake: Isla's side of a conversation with the player, which packets it may send and when (one Buffers, memfd only after a Fallback, fenced dmabuf frames, a frame rate cap, View's one picture, Export's full-size one, Watch's positions), pure and fuzzed.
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
    PlayIntake(uint32_t width, uint32_t height) : PlayIntake(width, height, false) {}

    void fallbackSent() { m_fallback = true; }
    Verdict ready(const Packet &p);
    Verdict buffers(const Packet &p);
    Verdict frame(const Packet &p, bool fenced, int64_t nowNs);
    bool memfd() const { return m_memfd; }

protected:
    // `within`: the buffers' size fits inside width x height (Watch's
    // box) instead of equalling it; the memfd's then equals the dmabufs'.
    PlayIntake(uint32_t width, uint32_t height, bool within)
        : m_width(width), m_height(height), m_within(within)
    {
    }

private:
    uint32_t m_width, m_height;
    bool m_within;
    uint32_t m_bufferWidth = 0, m_bufferHeight = 0;
    bool m_ready = false, m_dmabuf = false, m_memfd = false, m_fallback = false;
    RateLimit m_rate;
};

// Watch mode, after Isla's Open (the box `width` x `height`): Play's
// rules with the buffers fitted inside the box, plus Position: only after
// Ready, at most kMaxPositions in any one second window (state changes
// included), its time at most a second past Ready's duration when that is
// known.
class WatchIntake : public PlayIntake
{
public:
    static constexpr uint32_t kMaxPositions = 8;

    WatchIntake(uint32_t width, uint32_t height) : PlayIntake(width, height, true) {}

    Verdict ready(const Packet &p);
    Verdict position(const Packet &p, int64_t nowNs);

private:
    bool m_ready = false;
    int64_t m_durationUs = 0;
    int64_t m_positions[kMaxPositions] = {}; // the last accepted, a ring
    uint32_t m_positionCount = 0;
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

// View mode, after Isla's Open (the box `width` x `height`): Ready once,
// for a picture; then exactly one memfd Buffers of one slot fitted inside
// the box and within kMaxViewPixels, rows of width * 4 rounded up to 64
// bytes; then exactly one unfenced Frame{0}. Anything else is Malformed.
class ViewIntake
{
public:
    ViewIntake(uint32_t width, uint32_t height) : m_width(width), m_height(height) {}

    Verdict ready(const Packet &p);
    Verdict buffers(const Packet &p);
    Verdict frame(const Packet &p, bool fenced, int64_t nowNs);

private:
    enum class Stage { Open, Ready, Buffers, Done };
    uint32_t m_width, m_height;
    Stage m_stage = Stage::Open;
};

// Export mode (no box): Ready once, for a picture; then exactly one
// memfd Buffers of one slot at Ready's size (the source's own, upright),
// R G B A (AB24), rows of width * 4 rounded up to 64 bytes; then exactly
// one unfenced Frame{0}. Anything else is Malformed.
class ExportIntake
{
public:
    Verdict ready(const Packet &p);
    Verdict buffers(const Packet &p);
    Verdict frame(const Packet &p, bool fenced, int64_t nowNs);

private:
    enum class Stage { Open, Ready, Buffers, Done };
    uint32_t m_width = 0, m_height = 0;
    Stage m_stage = Stage::Open;
};

} // namespace wallproto
