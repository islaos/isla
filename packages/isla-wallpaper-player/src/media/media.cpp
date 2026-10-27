// libmpv for the player: the core, the decoder options, the render context, the core's events and Watch's asynchronous controls.
#include "media.h"

#include "../core/log.h"

#include <algorithm>
#include <cstdlib>
#include <cstring>
#include <mpv/render_gl.h>
#include <unistd.h>

namespace player {

using namespace wallproto;

namespace {

void wake(void *fd)
{
    const uint64_t one = 1;
    (void)!write(*static_cast<int *>(fd), &one, sizeof one);
}

bool flagOf(const mpv_event_property &prop)
{
    return prop.format == MPV_FORMAT_FLAG && *static_cast<int *>(prop.data) != 0;
}

} // namespace

Media::~Media()
{
    destroy();
}

bool Media::create(int wakeFd, const MediaSetup &setup)
{
    m_wakeFd = wakeFd;
    m_setup = setup;
    m_state = MediaState();
    m_state.paused = setup.paused;
    m_videoTrack = 0;
    m_audioTrack = 0;
    m_mpv = mpv_create();
    if (!m_mpv || !applyOptions(m_mpv, setup))
        return false;
    // ISLA_PLAYER_MPV_LOG=1: mpv's verbose log (debugging only).
    m_verbose = std::getenv("ISLA_PLAYER_MPV_LOG") != nullptr;
    mpv_request_log_messages(m_mpv, m_verbose ? "v" : "error");
    mpv_set_wakeup_callback(m_mpv, wake, &m_wakeFd);
    bool ok = mpv_initialize(m_mpv) >= 0 && mpv_observe_property(m_mpv, 0, "hwdec-current", MPV_FORMAT_STRING) >= 0
              && mpv_observe_property(m_mpv, 0, "time-pos", MPV_FORMAT_DOUBLE) >= 0;
    if (setup.accept == Accept::Motion)
        ok = ok && mpv_observe_property(m_mpv, 0, "pause", MPV_FORMAT_FLAG) >= 0
             && mpv_observe_property(m_mpv, 0, "eof-reached", MPV_FORMAT_FLAG) >= 0;
    return ok;
}

bool Media::startGl(Decoder decoder, void *(*getProcAddress)(void *, const char *))
{
    // Gpu: NVDEC through the CUDA interop (zero copy); software by itself
    // when there is no NVDEC. Cpu: no interop either, or mpv opens a CUDA
    // context anyway and pins the card in P2.
    // The fast profile: bilinear scaling, no dithering or peak detection.
    const bool gpu = decoder == DecoderGpu;
    const char *profile[] = {"apply-profile", "fast", nullptr};
    if (mpv_set_option_string(m_mpv, "hwdec", gpu ? "nvdec" : "no") < 0
        || mpv_set_option_string(m_mpv, "gpu-hwdec-interop", gpu ? "cuda" : "no") < 0
        || mpv_command(m_mpv, profile) < 0)
        return false;
    mpv_opengl_init_params gl = {getProcAddress, nullptr};
    mpv_render_param params[] = {{MPV_RENDER_PARAM_API_TYPE, const_cast<char *>(MPV_RENDER_API_TYPE_OPENGL)},
                                 {MPV_RENDER_PARAM_OPENGL_INIT_PARAMS, &gl},
                                 {MPV_RENDER_PARAM_INVALID, nullptr}};
    return startRender(params);
}

bool Media::startSw()
{
    // Bilinear scaling for the video tiles: a 320x180 tile shows no
    // difference from Lanczos, and it is a little cheaper. A picture keeps
    // zimg's Lanczos: it is looked at.
    const bool picture = m_setup.accept == Accept::Picture;
    if (mpv_set_option_string(m_mpv, "hwdec", "no") < 0 || mpv_set_option_string(m_mpv, "gpu-hwdec-interop", "no") < 0
        || mpv_set_option_string(m_mpv, "zimg-scaler", picture ? "lanczos" : "bilinear") < 0)
        return false;
    mpv_render_param params[] = {{MPV_RENDER_PARAM_API_TYPE, const_cast<char *>(MPV_RENDER_API_TYPE_SW)},
                                 {MPV_RENDER_PARAM_INVALID, nullptr}};
    return startRender(params);
}

// The tracks, the render context, then mpv goes on from its hook and
// creates the decoders. From here on, only asynchronous calls into the core.
bool Media::startRender(mpv_render_param *params)
{
    char track[24];
    std::snprintf(track, sizeof track, "%lld", static_cast<long long>(m_videoTrack));
    if (mpv_set_property_string(m_mpv, "vid", track) < 0)
        return false;
    if (m_audioTrack > 0) {
        std::snprintf(track, sizeof track, "%lld", static_cast<long long>(m_audioTrack));
        if (mpv_set_property_string(m_mpv, "aid", track) < 0)
            return false;
    }
    if (mpv_render_context_create(&m_render, m_mpv, params) < 0)
        return false;
    mpv_render_context_set_update_callback(m_render, wake, &m_wakeFd);
    return mpv_hook_continue(m_mpv, m_state.preloaded) >= 0;
}

void Media::setPaused(bool paused)
{
    set("pause", paused ? "yes" : "no");
}

void Media::set(const char *name, const char *value)
{
    const char *cmd[] = {"set", name, value, nullptr};
    mpv_command_async(m_mpv, 0, cmd);
}

void Media::seek(int64_t timeUs)
{
    char at[32];
    std::snprintf(at, sizeof at, "%.6f", double(timeUs) / 1e6);
    const char *cmd[] = {"seek", at, "absolute+exact", nullptr};
    mpv_command_async(m_mpv, 0, cmd);
}

Decoded Media::decoded(const Probe &probe)
{
    Decoded d;
    int64_t w = 0, h = 0;
    mpv_get_property(m_mpv, "video-dec-params/w", MPV_FORMAT_INT64, &w);
    mpv_get_property(m_mpv, "video-dec-params/h", MPV_FORMAT_INT64, &h);
    // Saturated, so the caller's caps refuse a size the header and the
    // probe never named; the probe's only when the decoder gave none.
    d.size.width = uint32_t(std::clamp<int64_t>(w, 0, UINT32_MAX));
    d.size.height = uint32_t(std::clamp<int64_t>(h, 0, UINT32_MAX));
    if (d.size.width == 0 || d.size.height == 0)
        d.size = {probe.width, probe.height};
    int64_t v = 0;
    mpv_get_property(m_mpv, "video-dec-params/rotate", MPV_FORMAT_INT64, &v);
    // mpv's rule: the frame's rotation first, else the container's.
    d.rotate = v > 0 ? uint32_t(v % 360) / 90 * 90 : probe.rotate;
    // "none", "straight" or "premultiplied" ("auto" is unavailable).
    char *alpha = mpv_get_property_string(m_mpv, "video-dec-params/alpha");
    d.alpha = alpha != nullptr && std::strcmp(alpha, "none") != 0;
    d.premultiplied = alpha != nullptr && std::strcmp(alpha, "premultiplied") == 0;
    mpv_free(alpha);
    return d;
}

void Media::drain()
{
    uint64_t count;
    (void)!read(m_wakeFd, &count, sizeof count);
    for (;;) {
        const mpv_event *e = mpv_wait_event(m_mpv, 0);
        if (e->event_id == MPV_EVENT_NONE)
            break;
        onEvent(*e);
    }
}

void Media::onEvent(const mpv_event &e)
{
    if (e.event_id == MPV_EVENT_LOG_MESSAGE) {
        const auto *m = static_cast<const mpv_event_log_message *>(e.data);
        if (logBudget())
            std::fprintf(stderr, "mpv: %s: %s", m->prefix, m->text);
    } else if (e.event_id == MPV_EVENT_HOOK) {
        const uint64_t id = static_cast<const mpv_event_hook *>(e.data)->id;
        // A later load of the same file (Watch's reopened loop): the
        // tracks are chosen already, go on at once.
        if (m_render)
            mpv_hook_continue(m_mpv, id);
        else
            m_state.preloaded = id;
    } else if (e.event_id == MPV_EVENT_END_FILE) {
        const auto *end = static_cast<const mpv_event_end_file *>(e.data);
        m_state.ended = true;
        m_state.endedInError = end->reason == MPV_END_FILE_REASON_ERROR;
    } else if (e.event_id == MPV_EVENT_PLAYBACK_RESTART) {
        m_state.restarts++;
    } else if (e.event_id == MPV_EVENT_PROPERTY_CHANGE) {
        onProperty(*static_cast<const mpv_event_property *>(e.data));
    }
}

void Media::onProperty(const mpv_event_property &prop)
{
    if (std::strcmp(prop.name, "hwdec-current") == 0 && prop.format == MPV_FORMAT_STRING) {
        m_state.decoderKnown = true;
        m_state.nvdec = std::strcmp(*static_cast<char **>(prop.data), "nvdec") == 0;
    } else if (std::strcmp(prop.name, "time-pos") == 0 && prop.format == MPV_FORMAT_DOUBLE) {
        const double t = *static_cast<double *>(prop.data);
        m_state.timeUs = t > 0 && t < double(kMaxTimeUs) / 1e6 ? int64_t(t * 1e6) : 0;
    } else if (std::strcmp(prop.name, "pause") == 0) {
        m_state.paused = flagOf(prop);
    } else if (std::strcmp(prop.name, "eof-reached") == 0) {
        m_state.eof = flagOf(prop);
    }
}

bool Media::frameWaiting()
{
    return m_render && (mpv_render_context_update(m_render) & MPV_RENDER_UPDATE_FRAME) != 0;
}

void Media::destroy()
{
    if (m_render)
        mpv_render_context_free(m_render);
    m_render = nullptr;
    if (m_mpv)
        mpv_terminate_destroy(m_mpv);
    m_mpv = nullptr;
}

} // namespace player
