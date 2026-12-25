// mpv's options per mode: what every mode shares, the demuxer and decoder whitelists, the decoder's pixel cap, View's picture options and Watch's end, loop and sound.
#include "media.h"

#include <cstdio>

namespace player {

namespace {

// Options every mode shares. No config, scripts, OSD, subtitles or fonts;
// mpv's own video output for the render API; no 242 ms stall at a loop's
// wrap; a bounded decoder thread count; no audio track until the probe
// picks one (Watch's sound).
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
    {"aid", "no"},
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
    {"video-latency-hacks", "yes"},
    {"vd-lavc-threads", "4"},
    // Direct rendering needs ADVANCED_CONTROL, which the player never sets;
    // off here too, so turning that on later cannot bring the hang back.
    {"vd-lavc-dr", "no"},
    {"idle", "yes"},
};

// View: the picture as decoded, rotated by the player (the software
// renderer ignores mpv's rotation); libavformat's stream probing skipped
// (it would decode the picture once more, before the size checks).
constexpr const char *kViewOptions[][2] = {
    {"video-rotate", "no"},
    {"demuxer-lavf-probe-info", "nostreams"},
    {"image-display-duration", "inf"},
};

// Watch's sound: raw s16le 48 kHz stereo, no header, pitch kept at any
// speed (scaletempo2).
constexpr const char *kAudioOptions[][2] = {
    {"ao", "pcm"},
    {"ao-pcm-waveheader", "no"},
    {"audio-format", "s16"},
    {"audio-samplerate", "48000"},
    {"audio-channels", "stereo"},
    {"audio-pitch-correction", "yes"},
};

// libavformat only reads the fd mpv hands it (no nested protocol) and only
// demuxes the mode's formats (a whitelist entry matches any of a demuxer's
// names: "mov" is "mov,mp4,m4a,3gp,3g2,mj2", "matroska" is
// "matroska,webm"). While probing streams it opens no decoder off the
// mode's list.
struct Whitelist
{
    const char *formats;
    const char *codecs;
};

Whitelist whitelistOf(Accept accept, bool audio)
{
    switch (accept) {
    case Accept::Picture:
        return {"png_pipe,jpeg_pipe,webp_pipe,webp_anim,gif,mov", "png,mjpeg,webp,webp_anim,gif,av1,libdav1d"};
    case Accept::Motion:
        return {"mov,matroska,gif,webp_anim", audio ? "h264,hevc,vp8,vp9,libvpx,libvpx-vp9,av1,libdav1d,gif,webp_anim,"
                                                      "aac,opus,libopus,vorbis,libvorbis,mp3float,mp3,flac"
                                                    : "h264,hevc,vp8,vp9,libvpx,libvpx-vp9,av1,libdav1d,gif,webp_anim"};
    default:
        return {"mov,matroska", "h264,hevc,vp8,vp9,libvpx,libvpx-vp9,av1,libdav1d"};
    }
}

bool setDemuxerOptions(mpv_handle *mpv, const Whitelist &list)
{
    char *keys[] = {const_cast<char *>("protocol_whitelist"), const_cast<char *>("format_whitelist"),
                    const_cast<char *>("codec_whitelist")};
    const char *strings[] = {"fd", list.formats, list.codecs};
    mpv_node values[3];
    for (int i = 0; i < 3; i++) {
        values[i].format = MPV_FORMAT_STRING;
        values[i].u.string = const_cast<char *>(strings[i]);
    }
    mpv_node_list nodes = {3, values, keys};
    mpv_node map;
    map.format = MPV_FORMAT_NODE_MAP;
    map.u.list = &nodes;
    return mpv_set_option(mpv, "demuxer-lavf-o", MPV_FORMAT_NODE, &map) >= 0;
}

template <size_t N>
bool setAll(mpv_handle *mpv, const char *const (&options)[N][2])
{
    for (const auto &kv : options)
        if (mpv_set_option_string(mpv, kv[0], kv[1]) < 0)
            return false;
    return true;
}

// The decoder's own pixel cap (libavcodec's max_pixels, libdav1d's
// frame_size_limit through it): every frame, whatever a header or the
// container said. View: its picture caps, and a damaged picture fails
// instead of showing grey.
bool setDecoderOptions(mpv_handle *mpv, Accept accept)
{
    const bool view = accept == Accept::Picture;
    char value[48];
    using namespace wallproto;
    std::snprintf(value, sizeof value, "%smax_pixels=%llu", view ? "err_detect=explode," : "",
                  static_cast<unsigned long long>(view ? kMaxImagePixels : uint64_t(kMaxWidth) * kMaxHeight));
    return mpv_set_option_string(mpv, "vd-lavc-o", value) >= 0;
}

} // namespace

bool applyOptions(mpv_handle *mpv, const MediaSetup &setup)
{
    const bool audio = setup.audioFd >= 0;
    bool ok = setDemuxerOptions(mpv, whitelistOf(setup.accept, audio)) && setAll(mpv, kOptions)
              && setDecoderOptions(mpv, setup.accept);
    char value[40];
    // No start at 0: mpv would seek there first, which the animated WebP
    // demuxer cannot do (it reads to the end and finds no frame).
    std::snprintf(value, sizeof value, "%.6f", double(setup.startUs) / 1e6);
    ok = ok && (setup.startUs == 0 || mpv_set_option_string(mpv, "start", value) >= 0)
         && mpv_set_option_string(mpv, "loop-file", setup.loop && !setup.reopenLoop ? "inf" : "no") >= 0
         && mpv_set_option_string(mpv, "loop-playlist", setup.loop && setup.reopenLoop ? "inf" : "no") >= 0
         && mpv_set_option_string(mpv, "pause", setup.paused ? "yes" : "no") >= 0
         // Play crops to fill the output; View and Watch fit inside it.
         && mpv_set_option_string(mpv, "panscan", setup.accept == Accept::Video ? "1.0" : "0.0") >= 0;
    if (setup.accept == Accept::Picture)
        ok = ok && setAll(mpv, kViewOptions);
    // Watch: the end holds the last frame (paused, eof-reached) until a
    // seek, instead of closing the file.
    if (setup.accept == Accept::Motion)
        ok = ok && mpv_set_option_string(mpv, "keep-open", "yes") >= 0;
    if (audio) {
        // The inherited pipe, reopened for writing through procfs (Landlock
        // allows a pipe: it is no path beneath any rule).
        std::snprintf(value, sizeof value, "/proc/self/fd/%d", setup.audioFd);
        ok = ok && setAll(mpv, kAudioOptions) && mpv_set_option_string(mpv, "ao-pcm-file", value) >= 0;
    }
    return ok;
}

} // namespace player
