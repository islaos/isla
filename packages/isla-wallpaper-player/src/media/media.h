// libmpv for the player: the options every mode shares, the probe before any decoding, the render context and the core's events.
#pragma once

#include "../core/policy.h"

#include <cstdint>
#include <mpv/client.h>
#include <mpv/render.h>

namespace player {

class Channel;

// What mpv's events said so far.
struct MediaState
{
    uint64_t preloaded = 0;   // the on_preloaded hook waiting: the probe can be read
    bool ended = false;       // END_FILE: nothing more will come
    bool endedInError = false;
    bool nvdec = false;       // hwdec-current is nvdec
    bool decoderKnown = false; // hwdec-current was reported
    int64_t timeUs = 0;       // time-pos, as last reported
};

// Thread rule: no MPV_RENDER_PARAM_ADVANCED_CONTROL, and once the render
// context exists the loop only calls mpv's asynchronous functions (the
// render API, mpv_wait_event, the *_async calls). See PROTOCOL.md, "The
// start hang".
class Media
{
public:
    ~Media();
    // mpv with the shared options; `loop` for Play. The wakeup callback
    // and the render update callback both write `wakeFd` (an eventfd).
    bool create(int wakeFd, bool loop, bool paused, int64_t startUs);
    // Loads `videoFd` and runs the loop until mpv has opened it and holds
    // in its on_preloaded hook: tracks known, none selected, no decoder
    // (Isla's packets go through `channel` meanwhile; `*played` when Isla
    // sent Play). Errors (not a video, too large, a codec off the list)
    // exit.
    Probe probe(Channel &channel, int videoFd, bool *played);

    // The decoder options, the render context, the video track, then the
    // hook goes on and mpv starts decoding: OpenGL (Play) with
    // `getProcAddress`, or software (Preview, Still).
    bool startGl(wallproto::Decoder decoder, void *(*getProcAddress)(void *, const char *));
    bool startSw();
    void setPaused(bool paused);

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
    Probe readProbe();

    mpv_handle *m_mpv = nullptr;
    mpv_render_context *m_render = nullptr;
    int m_wakeFd = -1;
    int64_t m_videoTrack = 0;
    bool m_verbose = false;
    MediaState m_state;
};

} // namespace player
