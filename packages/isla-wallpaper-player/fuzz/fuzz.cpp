// libFuzzer harness: raw bytes as packets with fd counts through both ends' checks, the player's Session state machine, the probe policy and picture fit, the receive path, real fd passing, Isla's intake machines, View's picture header reader, MediaMagic's sniff, and the memfd seal and buffer checks.
#include "../src/core/policy.h"
#include "../src/core/session.h"
#include "targets.h"
#include "wallproto.h"

#include <cstdlib>
#include <cstring>
#include <sys/socket.h>
#include <unistd.h>

using namespace wallproto;
using player::Session;
using player::Step;

namespace {

// One record: an op byte, an fd count byte, then a packet's 72 bytes.
constexpr size_t kRecord = 2 + sizeof(Packet);

void require(bool ok)
{
    if (!ok)
        std::abort();
}

// What a Step promises about the packet and the state.
void checkStep(const Session &s, const Packet &p, int fds, Step step)
{
    require(step != Step::None);
    const bool pooled = s.open().mode == ModePlay || s.open().mode == ModeWatch;
    if (step == Step::Open)
        require(p.kind == Open && s.opened() && checkForPlayer(p, fds)
                && fds == ((p.flags & kFlagAudio) != 0 ? 2 : 1) && (fds == 1 || p.mode == ModeWatch));
    if (step == Step::Release)
        require(p.index < kPool && s.free(p.index) && pooled);
    if (step == Step::Play)
        require(pooled && (s.open().flags & kFlagPreroll) != 0);
    if (step == Step::Fallback)
        require(s.fallenBack() && !s.announced() && pooled);
    if (step == Step::Control)
        require(p.kind == Control && fds == 0 && s.open().mode == ModeWatch && s.readySent());
    for (uint32_t i = 0; i < 64; i++)
        require(!s.free(i) || (s.announced() && i < kMaxSlots));
}

// The fit: inside the box and the pixel cap, aspect kept within a pixel's
// rounding, never upscaled.
void checkFit(const Packet &p)
{
    const uint32_t w = 1 + p.width % 20000, h = 1 + p.height % 20000;
    const uint32_t bw = 16 + p.stride % kMaxImageSide, bh = 16 + p.offset % kMaxImageSide;
    const player::Size s = player::fitInside(w, h, bw, bh, kMaxViewPixels);
    require(s.width >= 1 && s.height >= 1 && s.width <= bw && s.height <= bh && s.width <= w && s.height <= h);
    require(uint64_t(s.width) * s.height <= kMaxViewPixels);
    // Each side is off by a rounding at most (a pixel, or two when the cap
    // trimmed one): the cross products differ by about a side's length.
    const int64_t skew = int64_t(s.width) * h - int64_t(s.height) * w;
    require(skew <= 2 * int64_t(w + h) && skew >= -2 * int64_t(w + h));
}

// The player's probe policy on numbers taken from a packet, in each mode's
// rules: what it accepts, Isla accepts as Ready.
void checkPolicy(const Packet &p)
{
    static const char *const names[] = {"h264", "hevc", "vp8",   "vp9",       "av1", "png", "mjpeg",
                                        "webp", "gif",  "webp_anim", "mpeg2video", ""};
    static const player::Accept accepts[] = {player::Accept::Video, player::Accept::Picture, player::Accept::Motion};
    const player::Accept accept = accepts[p.mode % 3];
    player::Probe probe;
    probe.hasVideo = (p.flags & 1) != 0;
    probe.image = (p.flags & 2) != 0;
    probe.codecName = names[p.code % 12];
    probe.width = p.width;
    probe.height = p.height;
    probe.fpsMilli = p.fpsMilli;
    probe.durationUs = p.timeUs;
    const uint32_t refused = player::refuse(probe, accept);
    require(refused <= ErrorKernel);
    if (refused == 0) {
        Packet r = make(Ready);
        r.width = probe.width;
        r.height = probe.height;
        r.code = player::codecOf(probe.codecName, accept);
        r.decoder = player::chooseDecoder(Decoder(p.decoder % 3), probe);
        r.fpsMilli = probe.fpsMilli;
        r.timeUs = probe.durationUs;
        r.flags = player::readyFlags(probe, accept);
        // What the player sends after a probe it accepted, Isla accepts.
        require(r.decoder != DecoderAuto && (probe.durationUs < 0 || checkForIsla(r, 0)));
    }
    const uint32_t slots = player::previewSlots(p.fpsMilli);
    require(slots >= 1 && slots <= kMaxSlots);
    checkFit(p);
}

// The raw datagram path: `data` as one datagram, received as Isla's or
// the player's receive() would.
void checkReceive(int sv[2], const uint8_t *data, size_t size)
{
    if (::send(sv[0], data, size, MSG_DONTWAIT) < 0)
        return;
    Packet p;
    int fds[kMaxFds], count = -1;
    const Received r = receive(sv[1], &p, fds, &count, false);
    require(r != Received::Packet || (size == sizeof(Packet) && count == 0));
    require(r != Received::Malformed || count == 0);
}

} // namespace

extern "C" int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size)
{
    static int sv[2] = {-1, -1};
    if (sv[0] < 0 && socketpair(AF_UNIX, SOCK_SEQPACKET | SOCK_CLOEXEC, 0, sv) != 0)
        std::abort();
    Session session;
    for (size_t at = 0; at + kRecord <= size; at += kRecord) {
        const uint8_t op = data[at];
        const int fds = int(data[at + 1] % 6) - 1; // -1 to 4
        Packet p;
        std::memcpy(&p, data + at + 2, sizeof p);
        switch (op % 5) {
        case 0: { // a packet from Isla
            const Step step = session.handle(p, fds);
            checkStep(session, p, fds, step);
            if (step == Step::Fail || step == Step::Quit)
                session = Session(); // the player exits; a new one starts
            break;
        }
        case 1:
            checkForIsla(p, fds);
            checkPolicy(p);
            break;
        case 2: // the player sent Ready and Buffers
            session.sentReady();
            session.sentBuffers(p.mode == TransportMemfd ? TransportMemfd : TransportDmabuf,
                                p.mode == TransportMemfd ? 1 + p.index % kMaxSlots : kPool);
            break;
        case 3: // the player sent Frame
            session.sentFrame(p.index % (kMaxSlots + 4));
            break;
        default: { // the record's packet bytes, zero padded, cut to the fd byte's length
            uint8_t raw[sizeof(Packet) + 8] = {};
            std::memcpy(raw, &p, sizeof p);
            checkReceive(sv, raw, data[at + 1] % sizeof raw);
        }
        }
    }
    // The same bytes through the fd passing, intake, header, sniff and memfd targets.
    fuzz::fdPassing(data, size);
    fuzz::intakes(data, size);
    fuzz::pictureHeaders(data, size);
    fuzz::mediaMagic(data, size);
    fuzz::memfds(data, size);
    return 0;
}
