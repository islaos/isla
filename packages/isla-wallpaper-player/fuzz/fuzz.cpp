// libFuzzer harness: raw bytes as packets with fd counts through both ends' checks, the player's Session state machine, the probe policy, the receive path, real fd passing and Isla's intake machines.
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
    if (step == Step::Open)
        require(p.kind == Open && fds == 1 && s.opened() && checkForPlayer(p, fds));
    if (step == Step::Release)
        require(p.index < kPool && s.free(p.index) && s.open().mode == ModePlay);
    if (step == Step::Play)
        require(s.open().mode == ModePlay && (s.open().flags & kFlagPreroll) != 0);
    if (step == Step::Fallback)
        require(s.fallenBack() && !s.announced());
    for (uint32_t i = 0; i < 64; i++)
        require(!s.free(i) || (s.announced() && i < kMaxSlots));
}

// The player's probe policy on numbers taken from a packet.
void checkPolicy(const Packet &p)
{
    static const char *const names[] = {"h264", "hevc", "vp8", "vp9", "av1", "mpeg2video", ""};
    player::Probe probe;
    probe.hasVideo = (p.flags & 1) != 0;
    probe.codecName = names[p.code % 7];
    probe.width = p.width;
    probe.height = p.height;
    probe.fpsMilli = p.fpsMilli;
    probe.durationUs = p.timeUs;
    const uint32_t refused = player::refuse(probe);
    require(refused <= ErrorKernel);
    if (refused == 0) {
        Packet r = make(Ready);
        r.width = probe.width;
        r.height = probe.height;
        r.code = player::codecOf(probe.codecName);
        r.decoder = player::chooseDecoder(Decoder(p.decoder % 3), probe);
        r.fpsMilli = probe.fpsMilli;
        r.timeUs = probe.durationUs;
        // What the player sends after a probe it accepted, Isla accepts.
        require(r.decoder != DecoderAuto && (probe.durationUs < 0 || checkForIsla(r, 0)));
    }
    const uint32_t slots = player::previewSlots(p.fpsMilli);
    require(slots >= 1 && slots <= kMaxSlots);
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
        case 2: // the player sent Buffers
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
    // The same bytes through the fd passing and intake targets.
    fuzz::fdPassing(data, size);
    fuzz::intakes(data, size);
    return 0;
}
