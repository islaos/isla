// The limits after the probe, the codec allowlist and the decoder rule, in one place.
#include "policy.h"

#include <cstring>

namespace player {

using namespace wallproto;

namespace {

struct CodecName
{
    const char *name;
    Codec codec;
    bool autoCpu; // Auto may decode it on the processor
};

// The allowlist: mpv's codec names and Auto's processor codecs.
constexpr CodecName kCodecs[] = {
    {"h264", CodecH264, true}, {"hevc", CodecHevc, false}, {"vp8", CodecVp8, true},
    {"vp9", CodecVp9, true},   {"av1", CodecAv1, false},
};

const CodecName *find(const char *name)
{
    for (const CodecName &c : kCodecs)
        if (name && std::strcmp(name, c.name) == 0)
            return &c;
    return nullptr;
}

} // namespace

uint32_t codecOf(const char *name)
{
    const CodecName *c = find(name);
    return c ? uint32_t(c->codec) : 0;
}

uint32_t refuse(const Probe &probe)
{
    if (!probe.hasVideo)
        return ErrorNotVideo;
    if (probe.width > kMaxWidth || probe.height > kMaxHeight || probe.fpsMilli > kMaxFpsMilli
        || probe.durationUs > kMaxTimeUs)
        return ErrorTooLarge;
    if (codecOf(probe.codecName) == 0)
        return ErrorUnsupported;
    // A track without a size never decodes into a picture.
    if (probe.width == 0 || probe.height == 0)
        return ErrorNotVideo;
    return 0;
}

Decoder chooseDecoder(Decoder asked, const Probe &probe)
{
    if (asked != DecoderAuto)
        return asked;
    const CodecName *c = find(probe.codecName);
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
