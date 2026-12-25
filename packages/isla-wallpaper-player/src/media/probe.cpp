// The probe: the file opened and held in mpv's on_preloaded hook (tracks known, no decoder yet), its video track (and Watch's audio track) read and checked before any frame.
#include "media.h"

#include "../core/log.h"
#include "../sys/channel.h"

#include <cerrno>
#include <cstdio>
#include <cstring>
#include <poll.h>

namespace player {

using namespace wallproto;

namespace {

int64_t getInt(mpv_handle *mpv, const char *name)
{
    int64_t v = 0;
    return mpv_get_property(mpv, name, MPV_FORMAT_INT64, &v) >= 0 ? v : 0;
}

double getDouble(mpv_handle *mpv, const char *name)
{
    double v = 0;
    return mpv_get_property(mpv, name, MPV_FORMAT_DOUBLE, &v) >= 0 ? v : 0;
}

bool getFlag(mpv_handle *mpv, const char *name)
{
    int v = 0;
    return mpv_get_property(mpv, name, MPV_FORMAT_FLAG, &v) >= 0 && v != 0;
}

// A double in [0, limit] scaled to an integer, saturating above the limit
// (the probe's checks then refuse it).
template <typename T>
T scaled(double value, double scale, T limit)
{
    const double v = value * scale;
    return v > 0 ? (v < double(limit) ? T(v) : limit) : T(0);
}

} // namespace

Probe Media::probe(Channel &channel, int videoFd, bool *played, Size known)
{
    const int64_t started = nowUs();
    char url[40];
    std::snprintf(url, sizeof url, m_setup.reopenLoop ? "/proc/self/fd/%d" : "fd://%d", videoFd);
    const char *cmd[] = {"loadfile", url, nullptr};
    if (mpv_hook_add(m_mpv, 0, "on_preloaded", 0) < 0 || mpv_command(m_mpv, cmd) < 0)
        channel.fail(ErrorInternal);
    while (m_state.preloaded == 0 && !m_state.ended) {
        pollfd fds[2] = {{channel.fd(), POLLIN, 0}, {m_wakeFd, POLLIN, 0}};
        if (poll(fds, 2, -1) < 0 && errno != EINTR)
            channel.fail(ErrorInternal);
        Packet p;
        int fd;
        // Only Play may come this early; anything else is out of order.
        while (fds[0].revents != 0 && channel.next(false, &p, &fd) == Step::Play)
            *played = true;
        if (fds[1].revents & POLLIN)
            drain();
    }
    if (m_state.preloaded == 0)
        channel.fail(ErrorNotVideo);
    Probe probe = readProbe();
    if (probe.hasVideo && (probe.width == 0 || probe.height == 0)) {
        probe.width = known.width;
        probe.height = known.height;
    }
    if (const uint32_t code = refuse(probe, m_setup.accept)) {
        logLine("refused: %s %ux%u, %u mfps, %lld us (error %u)", probe.codecName, probe.width, probe.height,
                probe.fpsMilli, static_cast<long long>(probe.durationUs), code);
        channel.fail(code, probe);
    }
    logLine("probed %s %ux%u at %u mfps%s in %lld ms", probe.codecName, probe.width, probe.height, probe.fpsMilli,
            probe.hasAudio ? " with sound" : "", static_cast<long long>((nowUs() - started) / 1000));
    return probe;
}

// One video track's fields.
void Media::readVideo(int64_t i, Probe *probe)
{
    static char codec[32];
    char key[64];
    const auto field = [&](const char *name) {
        std::snprintf(key, sizeof key, "track-list/%lld/%s", static_cast<long long>(i), name);
        return key;
    };
    char *name = mpv_get_property_string(m_mpv, field("codec"));
    std::snprintf(codec, sizeof codec, "%s", name ? name : "");
    mpv_free(name);
    m_videoTrack = getInt(m_mpv, field("id"));
    probe->hasVideo = true;
    probe->image = getFlag(m_mpv, field("image"));
    probe->codecName = codec;
    probe->width = scaled<uint32_t>(double(getInt(m_mpv, field("demux-w"))), 1, UINT32_MAX);
    probe->height = scaled<uint32_t>(double(getInt(m_mpv, field("demux-h"))), 1, UINT32_MAX);
    const int64_t rotate = getInt(m_mpv, field("demux-rotation"));
    probe->rotate = rotate > 0 ? uint32_t(rotate % 360) / 90 * 90 : 0;
    // A picture has no rate (mpv says 1 fps).
    probe->fpsMilli = probe->image ? 0 : scaled<uint32_t>(getDouble(m_mpv, field("demux-fps")), 1000, UINT32_MAX);
}

// The first video track that is not a picture (cover art); View and Watch
// take a picture when there is nothing else. Watch with sound: the first
// allowlisted audio track.
Probe Media::readProbe()
{
    Probe probe;
    int64_t picture = -1;
    const int64_t count = getInt(m_mpv, "track-list/count");
    for (int64_t i = 0; i < count && i < 64; i++) {
        char key[64];
        std::snprintf(key, sizeof key, "track-list/%lld/type", static_cast<long long>(i));
        char *type = mpv_get_property_string(m_mpv, key);
        const bool video = type && std::strcmp(type, "video") == 0;
        const bool audio = type && std::strcmp(type, "audio") == 0;
        mpv_free(type);
        if (audio && m_setup.audioFd >= 0 && m_audioTrack == 0) {
            std::snprintf(key, sizeof key, "track-list/%lld/codec", static_cast<long long>(i));
            char *codec = mpv_get_property_string(m_mpv, key);
            std::snprintf(key, sizeof key, "track-list/%lld/id", static_cast<long long>(i));
            m_audioTrack = audioAllowed(codec) ? getInt(m_mpv, key) : 0;
            mpv_free(codec);
        }
        std::snprintf(key, sizeof key, "track-list/%lld/image", static_cast<long long>(i));
        if (video && getFlag(m_mpv, key))
            picture = picture < 0 ? i : picture;
        else if (video && !probe.hasVideo)
            readVideo(i, &probe);
    }
    if (!probe.hasVideo && picture >= 0 && m_setup.accept != Accept::Video)
        readVideo(picture, &probe);
    probe.hasAudio = m_audioTrack > 0;
    probe.durationUs = scaled<int64_t>(getDouble(m_mpv, "duration"), 1e6, INT64_MAX);
    return probe;
}

} // namespace player
