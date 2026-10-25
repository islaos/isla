// libmpv for the player: the shared options, the decoder options, the render context and the core's events.
#include "media.h"

#include "../core/log.h"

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

// Options every mode shares. No config, scripts, OSD, subtitles, audio or
// fonts; mpv's own video output for the render API; the picture cropped to
// fill the output; no 242 ms stall at a loop's wrap; a bounded decoder
// thread count.
constexpr const char *kOptions[][2] = {
    {"config", "no"},
    {"load-scripts", "no"},
    {"ytdl", "no"},
    {"osc", "no"},
    {"load-stats-overlay", "no"},
    {"load-console", "no"},
    {"load-auto-profiles", "no"},
    {"load-select", "no"},
    {"load-positioning", "no"},
    {"load-commands", "no"},
    {"load-context-menu", "no"},
    {"input-default-bindings", "no"},
    {"input-vo-keyboard", "no"},
    {"audio", "no"},
    {"sid", "no"},
    {"osd-level", "0"},
    {"osd-bar", "no"},
    {"osd-font-provider", "none"},
    {"sub-font-provider", "none"},
    {"sub-auto", "no"},
    {"audio-file-auto", "no"},
    {"cover-art-auto", "no"},
    {"autoload-files", "no"},
    {"vo", "libmpv"},
    {"keepaspect", "yes"},
    {"panscan", "1.0"},
    {"video-latency-hacks", "yes"},
    {"vd-lavc-threads", "4"},
    // Direct rendering needs ADVANCED_CONTROL, which the player never sets;
    // off here too, so turning that on later cannot bring the hang back.
    {"vd-lavc-dr", "no"},
    {"idle", "yes"},
};

// libavformat only reads the fd mpv hands it (no nested protocol) and
// only demuxes ISO-BMFF and Matroska ("mov,mp4,m4a,3gp,3g2,mj2" and
// "matroska,webm" are those demuxers' names: a whitelist entry matches
// any of a demuxer's names). While probing streams it opens no decoder
// off the allowlist.
bool setDemuxerOptions(mpv_handle *mpv)
{
    char protocols[] = "fd";
    char formats[] = "mov,matroska";
    char codecs[] = "h264,hevc,vp8,vp9,libvpx,libvpx-vp9,av1,libdav1d";
    char *keys[] = {const_cast<char *>("protocol_whitelist"), const_cast<char *>("format_whitelist"),
                    const_cast<char *>("codec_whitelist")};
    mpv_node values[3];
    char *strings[] = {protocols, formats, codecs};
    for (int i = 0; i < 3; i++) {
        values[i].format = MPV_FORMAT_STRING;
        values[i].u.string = strings[i];
    }
    mpv_node_list list = {3, values, keys};
    mpv_node map;
    map.format = MPV_FORMAT_NODE_MAP;
    map.u.list = &list;
    return mpv_set_option(mpv, "demuxer-lavf-o", MPV_FORMAT_NODE, &map) >= 0;
}

} // namespace

Media::~Media()
{
    destroy();
}

bool Media::create(int wakeFd, bool loop, bool paused, int64_t startUs)
{
    m_wakeFd = wakeFd;
    m_state = MediaState();
    m_mpv = mpv_create();
    if (!m_mpv)
        return false;
    bool ok = setDemuxerOptions(m_mpv);
    for (const auto &kv : kOptions)
        ok = ok && mpv_set_option_string(m_mpv, kv[0], kv[1]) >= 0;
    char start[32];
    std::snprintf(start, sizeof start, "%.6f", double(startUs) / 1e6);
    ok = ok && mpv_set_option_string(m_mpv, "start", start) >= 0
         && mpv_set_option_string(m_mpv, "loop-file", loop ? "inf" : "no") >= 0
         && mpv_set_option_string(m_mpv, "pause", paused ? "yes" : "no") >= 0;
    if (!ok)
        return false;
    // ISLA_PLAYER_MPV_LOG=1: mpv's verbose log (debugging only).
    m_verbose = std::getenv("ISLA_PLAYER_MPV_LOG") != nullptr;
    mpv_request_log_messages(m_mpv, m_verbose ? "v" : "error");
    mpv_set_wakeup_callback(m_mpv, wake, &m_wakeFd);
    return mpv_initialize(m_mpv) >= 0 && mpv_observe_property(m_mpv, 0, "hwdec-current", MPV_FORMAT_STRING) >= 0
           && mpv_observe_property(m_mpv, 0, "time-pos", MPV_FORMAT_DOUBLE) >= 0;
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
    // Bilinear scaling: a 320x180 tile shows no difference from Lanczos,
    // and it is a little cheaper (decoding dominates either way).
    if (mpv_set_option_string(m_mpv, "hwdec", "no") < 0 || mpv_set_option_string(m_mpv, "gpu-hwdec-interop", "no") < 0
        || mpv_set_option_string(m_mpv, "zimg-scaler", "bilinear") < 0)
        return false;
    mpv_render_param params[] = {{MPV_RENDER_PARAM_API_TYPE, const_cast<char *>(MPV_RENDER_API_TYPE_SW)},
                                 {MPV_RENDER_PARAM_INVALID, nullptr}};
    return startRender(params);
}

// The video track, the render context, then mpv goes on from its hook and
// creates the decoder. From here on, only asynchronous calls into the core.
bool Media::startRender(mpv_render_param *params)
{
    char track[24];
    std::snprintf(track, sizeof track, "%lld", static_cast<long long>(m_videoTrack));
    if (mpv_set_property_string(m_mpv, "vid", track) < 0 || mpv_render_context_create(&m_render, m_mpv, params) < 0)
        return false;
    mpv_render_context_set_update_callback(m_render, wake, &m_wakeFd);
    return mpv_hook_continue(m_mpv, m_state.preloaded) >= 0;
}

void Media::setPaused(bool paused)
{
    const char *cmd[] = {"set", "pause", paused ? "yes" : "no", nullptr};
    mpv_command_async(m_mpv, 0, cmd);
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
        m_state.preloaded = static_cast<const mpv_event_hook *>(e.data)->id;
    } else if (e.event_id == MPV_EVENT_END_FILE) {
        const auto *end = static_cast<const mpv_event_end_file *>(e.data);
        m_state.ended = true;
        m_state.endedInError = end->reason == MPV_END_FILE_REASON_ERROR;
    } else if (e.event_id == MPV_EVENT_PROPERTY_CHANGE) {
        const auto *prop = static_cast<const mpv_event_property *>(e.data);
        if (std::strcmp(prop->name, "hwdec-current") == 0 && prop->format == MPV_FORMAT_STRING) {
            m_state.decoderKnown = true;
            m_state.nvdec = std::strcmp(*static_cast<char **>(prop->data), "nvdec") == 0;
        } else if (std::strcmp(prop->name, "time-pos") == 0 && prop->format == MPV_FORMAT_DOUBLE) {
            const double t = *static_cast<double *>(prop->data);
            m_state.timeUs = t > 0 && t < double(kMaxTimeUs) / 1e6 ? int64_t(t * 1e6) : 0;
        }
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
