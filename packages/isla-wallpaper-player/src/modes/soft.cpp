// Preview and Still: decoded on the processor and drawn by libmpv's software renderer into a sealed memfd's slots; no GPU at all.
#include "modes.h"

#include "../core/cap.h"
#include "../core/log.h"
#include "../sys/memfd.h"
#include "common.h"

#include <vector>

namespace player {

using namespace wallproto;

namespace {

constexpr int64_t kPreviewUs = 2000000;

// Rows padded to 64 bytes, as the software renderer prefers.
uint32_t strideOf(uint32_t width)
{
    return (width * 4 + 63) / 64 * 64;
}

// mpv, the probe and the software renderer, then Ready and Buffers for
// `count` slots (from the probe when `count` is 0).
struct Soft
{
    Channel &channel;
    Media media;
    Probe probe;
    Slots slots;
    int wakeFd = -1;
    uint32_t count = 0; // the memfd's slots

    explicit Soft(Channel &c) : channel(c) {}

    void start(int videoFd, bool paused, uint32_t slotCount)
    {
        const Packet &open = channel.session().open();
        wakeFd = makeWakeFd(channel);
        bool played = false;
        if (!media.create(wakeFd, false, paused, open.timeUs))
            channel.fail(ErrorInternal);
        probe = media.probe(channel, videoFd, &played);
        count = slotCount == 0 ? previewSlots(probe.fpsMilli) : slotCount;
        if (!media.startSw() || !slots.create(count, strideOf(open.width), open.height))
            channel.fail(ErrorInternal, probe);
        channel.send(readyPacket(probe, DecoderCpu));
        Packet b = make(Buffers);
        b.mode = TransportMemfd;
        b.width = open.width;
        b.height = open.height;
        b.index = count;
        b.stride = strideOf(open.width);
        b.fourcc = kXbgr8888;
        const int fd = slots.fd();
        channel.send(b, &fd, 1);
    }

    // Waits for the next frame mpv has ready; false once the file ended.
    bool nextFrame()
    {
        for (;;) {
            const Woken w = waitFor(channel, wakeFd, -1);
            Packet p;
            int fd;
            // Only Quit is valid here, and it exits.
            while (w.socket && channel.next(false, &p, &fd) != Step::None) {
            }
            if (!w.media)
                continue;
            media.drain();
            checkEnded(channel, media, probe);
            if (media.frameWaiting())
                return true;
            if (media.state().ended)
                return false;
        }
    }

    // Draws the waiting frame into slot `index`, R G B X bytes, rows top
    // first.
    void render(uint32_t index)
    {
        const Packet &open = channel.session().open();
        int size[2] = {int(open.width), int(open.height)};
        size_t stride = strideOf(open.width);
        char format[] = "rgb0";
        mpv_render_param params[] = {{MPV_RENDER_PARAM_SW_SIZE, size},
                                     {MPV_RENDER_PARAM_SW_FORMAT, format},
                                     {MPV_RENDER_PARAM_SW_STRIDE, &stride},
                                     {MPV_RENDER_PARAM_SW_POINTER, slots.slot(index)},
                                     {MPV_RENDER_PARAM_INVALID, nullptr}};
        mpv_render_context_render(media.render(), params);
        mpv_render_context_report_swap(media.render());
    }

    void sendFrame(uint32_t index, int64_t timeUs)
    {
        Packet f = make(Frame);
        f.index = index;
        f.timeUs = timeUs;
        channel.send(f);
    }
};

// The stored slots again and again at the pace they landed, until Quit.
[[noreturn]] void replay(Soft &soft, const std::vector<int64_t> &times)
{
    const size_t n = times.size();
    const int64_t gap = n > 1 ? times[n - 1] / int64_t(n - 1) : 100000;
    const int64_t period = times[n - 1] + gap;
    int64_t base = nowUs() + gap;
    for (size_t i = 0;; i = (i + 1) % n) {
        if (i == 0 && base + period < nowUs())
            base = nowUs(); // late (a stalled machine): start over now
        const int64_t due = base + times[i];
        for (int64_t left = due - nowUs(); left > 0; left = due - nowUs()) {
            Packet p;
            int fd;
            if (waitFor(soft.channel, soft.wakeFd, int((left + 999) / 1000)).socket)
                while (soft.channel.next(false, &p, &fd) != Step::None) {
                }
        }
        soft.sendFrame(uint32_t(i), times[i]);
        if (i == n - 1)
            base += period;
    }
}

} // namespace

void runPreview(Channel &channel, int videoFd)
{
    Soft soft(channel);
    soft.start(videoFd, false, 0);
    std::vector<int64_t> times;
    Cap30 cap;
    int64_t first = 0;
    while (times.size() < soft.count && soft.nextFrame()) {
        if (cap.skip(frameTarget(soft.media.render()))) {
            skipFrame(soft.media.render());
            continue;
        }
        const uint32_t index = uint32_t(times.size());
        soft.render(index);
        const int64_t now = nowUs();
        first = index == 0 ? now : first;
        if (now - first >= kPreviewUs)
            break;
        soft.sendFrame(index, now - first);
        times.push_back(now - first);
    }
    if (times.empty())
        channel.fail(ErrorDecodeFailed, soft.probe);
    // Decoded: free the decoder, then only the slots are left.
    soft.media.destroy();
    logLine("preview: %zu frames", times.size());
    replay(soft, times);
}

void runStill(Channel &channel, int videoFd)
{
    Soft soft(channel);
    soft.start(videoFd, true, 1);
    if (!soft.nextFrame())
        channel.fail(ErrorDecodeFailed, soft.probe);
    soft.render(0);
    soft.sendFrame(0, soft.media.state().timeUs);
    quit(0);
}

} // namespace player
