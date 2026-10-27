// Watch mode: a video or an animated picture fitted inside Isla's box through the pool loop, with Isla's controls, rate-capped positions and optional sound into the inherited pipe.
#include "modes.h"

#include "../core/log.h"
#include "../media/header.h"
#include "pool.h"

#include <cstdio>

namespace player {

using namespace wallproto;

namespace {

// Positions in any second at most: under WatchIntake's 8, as packets land
// later than they leave and a burst may bunch up on Isla's side.
constexpr uint32_t kPositionBudget = 6;
// While playing, a position every 250 ms at most (4 a second).
constexpr int64_t kPositionGapUs = 250000;
constexpr int64_t kSecondUs = 1000000;

class Watcher : public PoolHook
{
public:
    Watcher(Media &media, Channel &channel, const Probe &probe) : m_media(media), m_channel(channel), m_probe(probe) {}

    void control(const Packet &p) override;
    void tick() override;
    int timeoutMs() const override;

private:
    uint32_t stateNow() const;
    // When the budget lets the next position go (now or later).
    int64_t freeAt() const;
    void send(int64_t now);

    Media &m_media;
    Channel &m_channel;
    const Probe &m_probe;
    uint32_t m_reported = 0; // the last state sent (StateSeeked: report the state next)
    uint32_t m_pending = 0;  // a state waiting for the budget, 0 when none
    uint64_t m_restarts = 0; // mpv's PLAYBACK_RESTART events seen
    bool m_seeking = false;  // a Control seek waits for its landing
    int64_t m_lastUs = 0;
    int64_t m_sent[kPositionBudget] = {}; // the last ones' times, a ring
    uint32_t m_count = 0;
};

void Watcher::control(const Packet &p)
{
    char value[32];
    switch (p.code) {
    case ControlPause:
    case ControlResume:
        m_media.setPaused(p.code == ControlPause);
        break;
    case ControlSeek:
        m_media.seek(p.timeUs);
        m_seeking = true;
        break;
    case ControlLoop:
        // A reopened file loops as a playlist of itself.
        m_media.set(m_media.setup().reopenLoop ? "loop-playlist" : "loop-file", p.index != 0 ? "inf" : "no");
        break;
    default: // ControlAudioDelay (checked)
        std::snprintf(value, sizeof value, "%.6f", double(p.timeUs) / 1e6);
        m_media.set("audio-delay", value);
        break;
    }
}

uint32_t Watcher::stateNow() const
{
    const MediaState &s = m_media.state();
    return s.eof ? StateEnded : s.paused ? StatePaused : StatePlaying;
}

int64_t Watcher::freeAt() const
{
    return m_count < kPositionBudget ? 0 : m_sent[m_count % kPositionBudget] + kSecondUs;
}

// A landed seek first, then a state change, then the clock while playing;
// a Seeked or a state change waiting is never replaced by the clock.
void Watcher::tick()
{
    const int64_t now = nowUs();
    const uint32_t state = stateNow();
    if (m_media.state().restarts != m_restarts) {
        m_restarts = m_media.state().restarts;
        if (m_seeking)
            m_pending = StateSeeked;
        m_seeking = false;
    }
    if (m_pending != StateSeeked && state != m_reported)
        m_pending = state;
    else if (m_pending == 0 && state == StatePlaying && now - m_lastUs >= kPositionGapUs)
        m_pending = StatePlaying;
    if (m_pending != 0 && now >= freeAt())
        send(now);
}

int Watcher::timeoutMs() const
{
    if (m_pending == 0)
        return -1;
    const int64_t wait = freeAt() - nowUs();
    return wait > 0 ? int((wait + 999) / 1000) : 0;
}

void Watcher::send(int64_t now)
{
    Packet p = make(Position);
    p.code = m_pending;
    const int64_t t = m_media.state().timeUs;
    p.timeUs = m_probe.durationUs > 0 && t > m_probe.durationUs ? m_probe.durationUs : t;
    m_channel.send(p);
    m_reported = m_pending;
    m_pending = 0;
    m_lastUs = now;
    m_sent[m_count++ % kPositionBudget] = now;
}

} // namespace

void runWatch(Channel &channel, int videoFd)
{
    const Packet open = channel.session().open();
    const int wakeFd = makeWakeFd(channel);
    Media media;
    MediaSetup setup;
    setup.accept = Accept::Motion;
    setup.loop = (open.flags & kFlagLoop) != 0;
    setup.paused = (open.flags & kFlagPreroll) != 0;
    setup.audioFd = channel.audioFd();
    // Seeking the animated WebP demuxer finds no frame, so it always starts from the top.
    setup.reopenLoop = animatedWebp(videoFd);
    setup.startUs = setup.reopenLoop ? 0 : open.timeUs;
    if (!media.create(wakeFd, setup))
        channel.fail(ErrorInternal);
    bool playAsked = false;
    const Probe probe = media.probe(channel, videoFd, &playAsked);
    const bool turned = probe.rotate == 90 || probe.rotate == 270;
    const Size upright = turned ? Size{probe.height, probe.width} : Size{probe.width, probe.height};
    // Letterboxed inside the box: never cropped, never upscaled.
    const Size fit = fitInside(upright.width, upright.height, open.width, open.height, kMaxViewPixels);
    Gpu gpu;
    if (!gpu.open(open.device) || !gpu.createPool(fit.width, fit.height))
        channel.fail(ErrorGpuUnavailable, probe);
    const Decoder chosen = chooseDecoder(Decoder(open.decoder), probe);
    const Decoder decoder = chosen == DecoderGpu && !gpu.nvidia() ? DecoderCpu : chosen;
    if (!media.startGl(decoder, Gpu::procAddress))
        channel.fail(ErrorGpuUnavailable, probe);
    Packet ready = readyPacket(probe, decoder, Accept::Motion);
    ready.width = upright.width;
    ready.height = upright.height;
    ready.flags |= probe.hasAudio ? kReadyAudio : 0;
    // A rate the container does not give (a GIF's): at most about 30 fps,
    // within what Isla's intake allows for an unknown rate.
    const bool cap30 = (open.flags & kFlagCap30) != 0 || probe.fpsMilli == 0;
    const PoolSetup pool = {videoFd, wakeFd, decoder, fit.width, fit.height, cap30, ready};
    Watcher watcher(media, channel, probe);
    logLine("watch: %ux%u into %ux%u%s", upright.width, upright.height, fit.width, fit.height,
            probe.hasAudio ? ", sound into the pipe" : "");
    PlayLoop(channel, media, gpu, probe, pool, &watcher).run(playAsked);
}

} // namespace player
