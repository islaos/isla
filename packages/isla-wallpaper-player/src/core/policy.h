// What the player accepts after probing a video and which decoder it runs: the limits, the codec allowlist and the Auto rule.
#pragma once

#include "wallproto.h"

#include <cstdint>

namespace player {

// The probed video track, before any frame is decoded. Zero is unknown.
struct Probe
{
    bool hasVideo = false;
    const char *codecName = ""; // mpv's codec name (track-list/N/codec)
    uint32_t width = 0;
    uint32_t height = 0;
    uint32_t fpsMilli = 0;
    int64_t durationUs = 0;
};

// The allowlisted codec of a probed name, or 0 when it is off the list.
uint32_t codecOf(const char *name);

// Error{code} after the probe, or 0 when the video may play.
uint32_t refuse(const Probe &probe);

// Auto: the processor below this many pixels a second (width * height *
// fps), the graphics card above. 0 for now, so Auto is always the
// graphics card; the threshold comes from the RAPL measurements
// (tools/wallpaper/rapl-decode.sh).
constexpr uint64_t kAutoCpuPixelRate = 0;

// The decoder to run: Gpu or Cpu, from Open's decoder and the probe.
wallproto::Decoder chooseDecoder(wallproto::Decoder asked, const Probe &probe);

// Frames a memfd needs for Preview: 2 s at up to 30 fps, at most
// kMaxSlots (all of them when the rate is unknown).
uint32_t previewSlots(uint32_t fpsMilli);

} // namespace player
