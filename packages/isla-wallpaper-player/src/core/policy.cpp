// The limits after the probe, the codec allowlists per mode, the picture fit and the decoder rule, in one place.
#include "policy.h"

#include <cmath>
#include <cstring>

namespace player {

using namespace wallproto;

namespace {

// Which modes take a codec.
constexpr uint32_t kVideo = 1u << 0;   // Play, Preview, Still
constexpr uint32_t kPicture = 1u << 1; // View
constexpr uint32_t kMotion = 1u << 2;  // Watch

struct CodecName
{
    const char *name;
    Codec codec;
    uint32_t accepts;
    bool autoCpu; // Auto may decode it on the processor
};

// The allowlist: mpv's codec names, the modes that take each and Auto's
// processor codecs. AV1 is AVIF's codec too; GIF and animated WebP play in
// Watch (only their animated demuxers are on Watch's list).
constexpr CodecName kCodecs[] = {
    {"h264", CodecH264, kVideo | kMotion, true},
    {"hevc", CodecHevc, kVideo | kMotion, false},
    {"vp8", CodecVp8, kVideo | kMotion, true},
    {"vp9", CodecVp9, kVideo | kMotion, true},
    {"av1", CodecAv1, kVideo | kPicture | kMotion, false},
    {"png", CodecPng, kPicture, false},
    {"mjpeg", CodecJpeg, kPicture, false},
    {"webp", CodecWebp, kPicture, false},
    {"webp_anim", CodecWebp, kPicture | kMotion, false},
    {"gif", CodecGif, kPicture | kMotion, false},
};

// Watch's sound: the audio codecs of the containers it plays.
constexpr const char *kAudioCodecs[] = {"aac", "opus", "vorbis", "mp3", "flac"};

uint32_t bitOf(Accept accept)
{
    return accept == Accept::Video ? kVideo : accept == Accept::Picture ? kPicture : kMotion;
}

const CodecName *find(const char *name, Accept accept)
{
    for (const CodecName &c : kCodecs)
        if (name && std::strcmp(name, c.name) == 0 && (c.accepts & bitOf(accept)) != 0)
            return &c;
    return nullptr;
}

} // namespace

bool pictureTooLarge(uint32_t width, uint32_t height)
{
    return width > kMaxImageSide || height > kMaxImageSide || uint64_t(width) * height > kMaxImagePixels;
}

namespace {

bool tooLarge(const Probe &probe, Accept accept)
{
    if (probe.fpsMilli > kMaxFpsMilli || probe.durationUs > kMaxTimeUs)
        return true;
    if (accept != Accept::Picture)
        return probe.width > kMaxWidth || probe.height > kMaxHeight;
    return pictureTooLarge(probe.width, probe.height);
}

} // namespace

uint32_t codecOf(const char *name, Accept accept)
{
    const CodecName *c = find(name, accept);
    return c ? uint32_t(c->codec) : 0;
}

bool audioAllowed(const char *name)
{
    for (const char *a : kAudioCodecs)
        if (name && std::strcmp(name, a) == 0)
            return true;
    return false;
}

uint32_t refuse(const Probe &probe, Accept accept)
{
    if (!probe.hasVideo)
        return ErrorNotVideo;
    if (tooLarge(probe, accept))
        return ErrorTooLarge;
    if (codecOf(probe.codecName, accept) == 0)
        return ErrorUnsupported;
    // A track without a size never decodes into a picture.
    if (probe.width == 0 || probe.height == 0)
        return ErrorNotVideo;
    return 0;
}

uint32_t readyFlags(const Probe &probe, Accept accept)
{
    const uint32_t codec = codecOf(probe.codecName, accept);
    const bool animatedPicture = !probe.image && (codec == CodecGif || codec == CodecWebp);
    if (accept == Accept::Picture)
        return kReadyImage | (probe.image ? 0 : kReadyAnimated);
    if (accept == Accept::Motion && (probe.image || animatedPicture))
        return kReadyImage | (animatedPicture ? kReadyAnimated : 0);
    return 0;
}

Size fitInside(uint32_t width, uint32_t height, uint32_t boxWidth, uint32_t boxHeight, uint64_t maxPixels)
{
    const double w = width > 0 ? width : 1, h = height > 0 ? height : 1;
    double scale = std::fmin(1.0, std::fmin(boxWidth / w, boxHeight / h));
    scale = std::fmin(scale, std::sqrt(double(maxPixels) / (w * h)));
    Size s;
    s.width = uint32_t(std::fmax(1.0, std::fmin(double(boxWidth), std::floor(w * scale + 0.5))));
    s.height = uint32_t(std::fmax(1.0, std::fmin(double(boxHeight), std::floor(h * scale + 0.5))));
    // Rounding up may cross the pixel cap by a row or a column.
    while (uint64_t(s.width) * s.height > maxPixels && (s.width > 1 || s.height > 1)) {
        if (s.width >= s.height)
            s.width--;
        else
            s.height--;
    }
    return s;
}

Decoder chooseDecoder(Decoder asked, const Probe &probe)
{
    if (asked != DecoderAuto)
        return asked;
    const CodecName *c = find(probe.codecName, Accept::Motion);
    const uint64_t rate = uint64_t(probe.width) * probe.height * probe.fpsMilli / 1000;
    return c && c->autoCpu && probe.fpsMilli > 0 && rate <= kAutoCpuPixelRate ? DecoderCpu : DecoderGpu;
}

uint32_t previewSlots(uint32_t fpsMilli)
{
    if (fpsMilli == 0)
        return kMaxSlots;
    const uint32_t shown = fpsMilli < 30000 ? fpsMilli : 30000;
    const uint32_t slots = (2 * shown + 999) / 1000;
    return slots < 1 ? 1 : slots > kMaxSlots ? kMaxSlots : slots;
}

} // namespace player
