// What the player accepts after probing a source and which decoder it runs: the limits, the codec allowlists per mode, the picture fit and the Auto rule.
#pragma once

#include "wallproto.h"

#include <cstdint>

namespace player {

// The probed video track, before any frame is decoded. Zero is unknown.
struct Probe
{
    bool hasVideo = false;
    bool image = false;         // mpv's image flag: a single picture (not GIF or animated WebP)
    const char *codecName = ""; // mpv's codec name (track-list/N/codec)
    uint32_t width = 0;         // as stored, before the rotation
    uint32_t height = 0;
    uint32_t rotate = 0;        // the container's rotation, clockwise degrees (0, 90, 180, 270)
    uint32_t fpsMilli = 0;
    int64_t durationUs = 0;
    bool hasAudio = false;      // an allowlisted audio track (Watch with sound)
};

// What a mode plays: Play, Preview and Still videos; View pictures (still
// and animated); Watch videos and animated pictures.
enum class Accept { Video, Picture, Motion };

// The allowlisted codec of a probed name for `accept`, or 0 when it is off
// the list.
uint32_t codecOf(const char *name, Accept accept);
// Whether an audio codec (mpv's name) may be decoded for Watch's sound.
bool audioAllowed(const char *name);

// Whether a picture's sides cross View's caps (kMaxImageSide a side,
// kMaxImagePixels in all).
bool pictureTooLarge(uint32_t width, uint32_t height);

// Error{code} after the probe, or 0 when the source may play.
uint32_t refuse(const Probe &probe, Accept accept);

// Ready's kReady* flags for a probed source.
uint32_t readyFlags(const Probe &probe, Accept accept);

struct Size
{
    uint32_t width = 0;
    uint32_t height = 0;
};
// `width` x `height` scaled to fit inside the box and within `maxPixels`,
// aspect kept, never upscaled, at least 1x1.
Size fitInside(uint32_t width, uint32_t height, uint32_t boxWidth, uint32_t boxHeight, uint64_t maxPixels);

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
