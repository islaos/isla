// libmpv for the player: the options per mode, the probe before any decoding, the render context, the core's events and Watch's controls.
#pragma once

#include "../core/policy.h"

#include <cstdint>
#include <mpv/client.h>
#include <mpv/render.h>

namespace player {

class Channel;

// How a mode sets mpv up.
struct MediaSetup
{
    Accept accept = Accept::Video; // the whitelists, the probe's rules, the fit
    bool loop = false;
    bool paused = false;
    int64_t startUs = 0;
    int audioFd = -1; // Watch with sound: raw PCM into this pipe
    // Watch, an animated WebP (its demuxer cannot seek): read through
    // /proc/self/fd (a fresh offset each time) and loop by opening it again.
    bool reopenLoop = false;
};

// The picture View decoded: its size as stored, the rotation that turns it
// upright (clockwise degrees: 0, 90, 180, 270) and its alpha.
struct Decoded
{
    Size size;
    uint32_t rotate = 0;
    bool alpha = false;
    bool premultiplied = false;
};

// What mpv's events said so far.
struct MediaState
{
    uint64_t preloaded = 0;    // the on_preloaded hook waiting: the probe can be read
    bool ended = false;        // END_FILE: nothing more will come
    bool endedInError = false;
    bool nvdec = false;        // hwdec-current is nvdec
    bool decoderKnown = false; // hwdec-current was reported
    int64_t timeUs = 0;        // time-pos, as last reported
    bool paused = false;       // pause (Watch)
    bool eof = false;          // eof-reached: the end, held (Watch)
    uint64_t restarts = 0;     // PLAYBACK_RESTART events: a seek landed (Watch)
};

// mpv's options for `setup` (options.cpp), before mpv_initialize.
bool applyOptions(mpv_handle *mpv, const MediaSetup &setup);

// Thread rule: no MPV_RENDER_PARAM_ADVANCED_CONTROL, and once the render
// context exists the loop only calls mpv's asynchronous functions (the
// render API, mpv_wait_event, the *_async calls). See PROTOCOL.md, "The
// start hang". View's decoded() is the one exception, after its only
// frame landed.
class Media
{
public:
    ~Media();
    // mpv with `setup`'s options. The wakeup callback and the render
    // update callback both write `wakeFd` (an eventfd).
    bool create(int wakeFd, const MediaSetup &setup);
    const MediaSetup &setup() const { return m_setup; }
    // Loads `videoFd` and runs the loop until mpv has opened it and holds
    // in its on_preloaded hook: tracks known, none selected, no decoder
    // (Isla's packets go through `channel` meanwhile; `*played` when Isla
    // sent Play). Errors (not a video, too large, a codec off the list)
    // exit. `known`: a size read from the file's header (View), used when
    // libavformat found none and checked the same way.
    Probe probe(Channel &channel, int videoFd, bool *played, Size known = Size());

    // The decoder options, the render context, the tracks, then the hook
    // goes on and mpv starts decoding: OpenGL (Play, Watch) with
    // `getProcAddress`, or software (Preview, Still, View).
    bool startGl(wallproto::Decoder decoder, void *(*getProcAddress)(void *, const char *));
    bool startSw();
    void setPaused(bool paused);
    // mpv's `set name value`, asynchronous (Watch's controls).
    void set(const char *name, const char *value);
    // An exact absolute seek, asynchronous.
    void seek(int64_t timeUs);

    // The decoded picture (the rotation is the container's when the frame
    // has none; the size the probe's only when the decoder gave none, and
    // unchecked: the caller refuses it above its caps). Synchronous: View
    // only, once its frame is waiting (direct rendering is off, so the
    // decoder never waits on this thread).
    Decoded decoded(const Probe &probe);

    // Every waiting event (call when the eventfd fired; it is drained here).
    void drain();
    const MediaState &state() const { return m_state; }
    // mpv_render_context_update: whether a frame waits to be rendered.
    bool frameWaiting();
    mpv_render_context *render() const { return m_render; }
    // Frees the render context and the core (the decoder with them).
    void destroy();

private:
    bool startRender(mpv_render_param *params);
    void onEvent(const mpv_event &e);
    void onProperty(const mpv_event_property &prop);
    Probe readProbe();
    void readVideo(int64_t index, Probe *probe);

    mpv_handle *m_mpv = nullptr;
    mpv_render_context *m_render = nullptr;
    MediaSetup m_setup;
    int m_wakeFd = -1;
    int64_t m_videoTrack = 0;
    int64_t m_audioTrack = 0; // 0: none
    bool m_verbose = false;
    MediaState m_state;
};

} // namespace player
