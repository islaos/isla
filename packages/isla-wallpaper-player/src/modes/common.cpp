// What the modes share: the wake eventfd, Ready, the wait, skipping a frame and the end of a file in error.
#include "common.h"

#include "../core/log.h"

#include <cerrno>
#include <poll.h>
#include <sys/eventfd.h>

namespace player {

using namespace wallproto;

int makeWakeFd(Channel &channel)
{
    const int fd = eventfd(0, EFD_CLOEXEC | EFD_NONBLOCK);
    if (fd < 0)
        channel.fail(ErrorInternal);
    return fd;
}

Packet readyPacket(const Probe &probe, Decoder decoder, Accept accept)
{
    Packet r = make(Ready);
    r.width = probe.width;
    r.height = probe.height;
    r.code = codecOf(probe.codecName, accept);
    r.decoder = decoder;
    r.fpsMilli = probe.fpsMilli;
    r.timeUs = probe.durationUs;
    r.flags = readyFlags(probe, accept);
    return r;
}

Woken waitFor(Channel &channel, int wakeFd, int timeoutMs)
{
    pollfd fds[2] = {{channel.fd(), POLLIN, 0}, {wakeFd, POLLIN, 0}};
    if (poll(fds, 2, timeoutMs) < 0 && errno != EINTR)
        channel.fail(ErrorInternal);
    Woken w;
    w.socket = fds[0].revents != 0;
    w.media = (fds[1].revents & POLLIN) != 0;
    return w;
}

void skipFrame(mpv_render_context *render)
{
    int skip = 1;
    mpv_render_param params[] = {{MPV_RENDER_PARAM_SKIP_RENDERING, &skip}, {MPV_RENDER_PARAM_INVALID, nullptr}};
    mpv_render_context_render(render, params);
    mpv_render_context_report_swap(render);
}

int64_t frameTarget(mpv_render_context *render)
{
    mpv_render_frame_info info = {};
    mpv_render_param param = {MPV_RENDER_PARAM_NEXT_FRAME_INFO, &info};
    if (mpv_render_context_get_info(render, param) < 0 || (info.flags & MPV_RENDER_FRAME_INFO_PRESENT) == 0)
        return 0;
    return info.target_time;
}

void checkEnded(Channel &channel, const Media &media, const Probe &probe)
{
    if (media.state().ended && media.state().endedInError) {
        logLine("decoding failed");
        channel.fail(ErrorDecodeFailed, probe);
    }
}

} // namespace player
