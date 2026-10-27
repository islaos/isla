// View and Export modes: a picture's size checked from its header, the probe and the decoder, decoded once on the processor, drawn upright (View: fitted, over a checkerboard where transparent; Export: at its own size with straight alpha) into a one-slot memfd sealed against writes, then the player exits.
#include "modes.h"

#include "../core/log.h"
#include "../media/header.h"
#include "../sys/memfd.h"
#include "common.h"

#include <cstring>
#include <vector>

namespace player {

using namespace wallproto;

namespace {

// The checkerboard under transparent pixels: squares of kTile buffer
// pixels in two neutral greys.
constexpr uint32_t kTile = 16;
constexpr uint32_t kLight = 204;
constexpr uint32_t kDark = 153;

// The pixels over the checkerboard, in place (straight or premultiplied
// alpha); the alpha byte is then padding (XB24).
void overCheckerboard(uint8_t *rows, uint32_t width, uint32_t height, size_t stride, bool premultiplied)
{
    for (uint32_t y = 0; y < height; y++) {
        uint8_t *p = rows + y * stride;
        for (uint32_t x = 0; x < width; x++, p += 4) {
            const uint32_t a = p[3];
            if (a == 255)
                continue;
            const uint32_t grey = ((x / kTile + y / kTile) & 1) != 0 ? kDark : kLight;
            for (int c = 0; c < 3; c++) {
                const uint32_t own = premultiplied ? p[c] * 255 : p[c] * a;
                const uint32_t v = (own + grey * (255 - a) + 127) / 255;
                p[c] = uint8_t(v < 255 ? v : 255);
            }
        }
    }
}

// `src` (`width` x `height`) turned `rotate` degrees clockwise into `dst`.
void rotateInto(const uint8_t *src, size_t srcStride, uint32_t width, uint32_t height, uint32_t rotate, uint8_t *dst,
                size_t dstStride)
{
    const uint32_t outWidth = rotate == 180 ? width : height, outHeight = rotate == 180 ? height : width;
    for (uint32_t y = 0; y < outHeight; y++) {
        uint8_t *out = dst + y * dstStride;
        for (uint32_t x = 0; x < outWidth; x++, out += 4) {
            const uint32_t sx = rotate == 90 ? y : rotate == 180 ? width - 1 - x : width - 1 - y;
            const uint32_t sy = rotate == 90 ? height - 1 - x : rotate == 180 ? height - 1 - y : x;
            std::memcpy(out, src + sy * srcStride + size_t(sx) * 4, 4);
        }
    }
}

// Waits for the decoded picture; a file that ends without one is damaged.
void waitFrame(Channel &channel, Media &media, int wakeFd, const Probe &probe)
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
            return;
        if (media.state().ended)
            channel.fail(ErrorDecodeFailed, probe);
    }
}

// Export's R G B A: an opaque picture's padding byte made opaque, a
// premultiplied one's colours divided back (PNG stores straight alpha).
void straightAlpha(uint8_t *rows, uint32_t width, uint32_t height, size_t stride, const Decoded &d)
{
    for (uint32_t y = 0; y < height; y++) {
        uint8_t *p = rows + y * stride;
        for (uint32_t x = 0; x < width; x++, p += 4) {
            const uint32_t a = d.alpha ? p[3] : 255;
            p[3] = uint8_t(a);
            if (!d.premultiplied || a == 255)
                continue;
            for (int c = 0; c < 3; c++) {
                const uint32_t v = a == 0 ? 0 : (p[c] * 255 + a / 2) / a;
                p[c] = uint8_t(v < 255 ? v : 255);
            }
        }
    }
}

// The software renderer's picture of `size` into `rows`: R G B A when the
// picture has alpha (View: then laid over the checkerboard), else R G B X
// (Export: X made opaque).
void draw(Media &media, uint8_t *rows, Size size, size_t stride, const Decoded &d, bool exporting)
{
    int sw[2] = {int(size.width), int(size.height)};
    char format[8];
    std::snprintf(format, sizeof format, "%s", d.alpha ? "rgba" : "rgb0");
    mpv_render_param params[] = {{MPV_RENDER_PARAM_SW_SIZE, sw},
                                 {MPV_RENDER_PARAM_SW_FORMAT, format},
                                 {MPV_RENDER_PARAM_SW_STRIDE, &stride},
                                 {MPV_RENDER_PARAM_SW_POINTER, rows},
                                 {MPV_RENDER_PARAM_INVALID, nullptr}};
    mpv_render_context_render(media.render(), params);
    if (exporting)
        straightAlpha(rows, size.width, size.height, stride, d);
    else if (d.alpha)
        overCheckerboard(rows, size.width, size.height, stride, d.premultiplied);
}

// The picture drawn upright into the slot of `fit` (drawn as stored into
// a scratch buffer, then turned, when it carries a rotation).
void drawUpright(Media &media, uint8_t *slot, Size fit, const Decoded &d, bool exporting)
{
    if (d.rotate == 0) {
        draw(media, slot, fit, softStride(fit.width), d, exporting);
        return;
    }
    const bool turned = d.rotate == 90 || d.rotate == 270;
    const Size drawn = turned ? Size{fit.height, fit.width} : fit;
    std::vector<uint8_t> rows(size_t(softStride(drawn.width)) * drawn.height);
    draw(media, rows.data(), drawn, softStride(drawn.width), d, exporting);
    rotateInto(rows.data(), softStride(drawn.width), drawn.width, drawn.height, d.rotate, slot, softStride(fit.width));
}

// Ready (the upright size), Buffers and Frame{0} for the drawn slot.
void send(Channel &channel, const Probe &probe, Size upright, Size fit, int memfd, bool exporting)
{
    Packet ready = readyPacket(probe, DecoderCpu, Accept::Picture);
    ready.width = upright.width;
    ready.height = upright.height;
    channel.send(ready);
    Packet b = make(Buffers);
    b.mode = TransportMemfd;
    b.width = fit.width;
    b.height = fit.height;
    b.index = 1;
    b.stride = softStride(fit.width);
    b.fourcc = exporting ? kAbgr8888 : kXbgr8888;
    channel.send(b, &memfd, 1);
    channel.send(make(Frame));
}

// A size the header or the decoder named above View's caps.
[[noreturn]] void refuseSize(Channel &channel, Size size, const char *who)
{
    Probe probe;
    probe.width = size.width;
    probe.height = size.height;
    logLine("refused: %s says %ux%u", who, size.width, size.height);
    channel.fail(ErrorTooLarge, probe);
}

// Both modes: View fits the picture inside Open's box and within
// kMaxViewPixels; Export keeps its own size (the caps already held).
[[noreturn]] void runPicture(Channel &channel, int videoFd, bool exporting)
{
    const Packet open = channel.session().open();
    // The header's size first: an honest bomb never reaches libavformat;
    // the decoder's own cap stops a dishonest one.
    const PictureHeader header = pictureHeader(videoFd);
    if (header.refusal) {
        logLine("refused: %s", header.refusal);
        channel.fail(ErrorTooLarge);
    }
    if (pictureTooLarge(header.size.width, header.size.height))
        refuseSize(channel, header.size, "the header");
    const int wakeFd = makeWakeFd(channel);
    Media media;
    MediaSetup setup;
    setup.accept = Accept::Picture;
    setup.paused = true;
    bool played = false;
    if (!media.create(wakeFd, setup))
        channel.fail(ErrorInternal);
    const Probe probe = media.probe(channel, videoFd, &played, header.size);
    if (!media.startSw())
        channel.fail(ErrorInternal, probe);
    waitFrame(channel, media, wakeFd, probe);
    const Decoded d = media.decoded(probe);
    if (pictureTooLarge(d.size.width, d.size.height))
        refuseSize(channel, d.size, "the decoder");
    const bool turned = d.rotate == 90 || d.rotate == 270;
    const Size upright = turned ? Size{d.size.height, d.size.width} : d.size;
    const Size fit = exporting ? upright : fitInside(upright.width, upright.height, open.width, open.height, kMaxViewPixels);
    Slots slots;
    if (!slots.create(1, softStride(fit.width), fit.height, Slots::Seal::Later))
        channel.fail(ErrorInternal, probe);
    drawUpright(media, slots.slot(0), fit, d, exporting);
    // Drawn before it goes out: sealed against writes too, unmapped here.
    if (!slots.freeze())
        channel.fail(ErrorInternal, probe);
    send(channel, probe, upright, fit, slots.fd(), exporting);
    logLine("%s: %ux%u%s turned %u into %ux%u, frame %lld ms after start", exporting ? "export" : "view",
            upright.width, upright.height, d.alpha ? " with alpha" : "", d.rotate, fit.width, fit.height,
            static_cast<long long>((nowUs() - startedUs()) / 1000));
    quit(0);
}

} // namespace

void runView(Channel &channel, int videoFd)
{
    runPicture(channel, videoFd, false);
}

void runExport(Channel &channel, int videoFd)
{
    runPicture(channel, videoFd, true);
}

} // namespace player
