// The player's protocol: fixed-size packets over an AF_UNIX SOCK_SEQPACKET pair, fds by SCM_RIGHTS, checked the same way by both ends.
#pragma once

#include <cstddef>
#include <cstdint>

// Isla (the shell, Isla.Wallpaper's items) and isla-wallpaper-player speak
// in Packets: one per datagram, every field always present, the ones a
// kind does not use zero. A packet that fails its check (size, magic,
// kind, the fds it carries, a number out of range) ends the conversation:
// the player exits, Isla kills the player. PROTOCOL.md tells the order.
namespace wallproto {

constexpr uint32_t kMagic = 0x31574c49; // "ILW1" read little endian
// The dmabuf pool of Play mode.
constexpr uint32_t kPool = 3;
// A memfd's slots at most (Preview: 2 s at up to 30 fps).
constexpr uint32_t kMaxSlots = 60;
constexpr uint32_t kMaxFds = 3;
constexpr uint32_t kMaxWidth = 7680;
constexpr uint32_t kMaxHeight = 4320;
constexpr uint32_t kMinSize = 16;
constexpr uint32_t kMaxFpsMilli = 240000;
constexpr int64_t kMaxTimeUs = 6LL * 3600 * 1000000;
// The render node minors a device may name (/dev/dri/renderD128 on).
constexpr uint32_t kMinRenderMinor = 128;
constexpr uint32_t kMaxRenderMinor = 255;

// DRM fourccs: R, G, B, A bytes in memory (GL_RGBA8), and R, G, B, X.
constexpr uint32_t kAbgr8888 = 0x34324241; // "AB24"
constexpr uint32_t kXbgr8888 = 0x34324258; // "XB24"

enum Kind : uint32_t {
    // Isla to the player.
    Open = 1,     // + 1 fd, the video, read only; mode, decoder, size, flags, device, timeUs
    Play = 2,     // Play mode: play (after a preroll)
    Release = 3,  // index: Isla no longer reads that buffer; + 0 or 1 fd, a sync_file its reads signal
    Fallback = 4, // the dmabufs did not import: send Play's frames through a memfd
    Quit = 5,     // exit now
    // The player to Isla.
    Ready = 32,   // the video: width, height (its own), code (Codec), decoder used, fpsMilli, timeUs (duration)
    Buffers = 33, // mode (Transport), width, height, stride, offset, fourcc, modifier, index (count); + the fds
    Frame = 34,   // index: buffer or slot to show; timeUs: its time; + 0 or 1 fd, a sync_file its render signals
    Error = 35,   // code (ErrorCode); the player exits after it
};

// Open's mode. Play: live, looping, at the output's size, GL on `device`,
// frames through the dmabuf pool. Preview: the first 2 s at most at up to
// 30 fps, decoded once on the processor into a memfd's slots, then shown
// again from them in a loop. Still: one frame into a one-slot memfd, then
// the player exits. Preview and Still never touch a GPU.
enum Mode : uint32_t { ModePlay = 1, ModePreview = 2, ModeStill = 3 };
enum Decoder : uint32_t { DecoderAuto = 0, DecoderGpu = 1, DecoderCpu = 2 };
enum Transport : uint32_t { TransportDmabuf = 1, TransportMemfd = 2 };
enum Codec : uint32_t { CodecH264 = 1, CodecHevc = 2, CodecVp8 = 3, CodecVp9 = 4, CodecAv1 = 5 };
enum ErrorCode : uint32_t {
    ErrorNotVideo = 1,       // no video track, or a container mpv's whitelist refuses
    ErrorTooLarge = 2,       // above 7680x4320, 240 fps or 6 h
    ErrorUnsupported = 3,    // a codec off the allowlist
    ErrorDecodeFailed = 4,   // the file is damaged or the decoder gave up
    ErrorGpuUnavailable = 5, // no EGL device, context or dmabuf export
    ErrorInternal = 6,       // anything else (a bad packet from Isla included)
    ErrorKernel = 7,         // no Landlock with truncation (ABI 3, Linux 6.2): the player will not run
};

// Open's flags.
constexpr uint32_t kFlagCap30 = 1u << 0;   // render at most about 30 fps (frames skipped, not retimed)
constexpr uint32_t kFlagPreroll = 1u << 1; // Play mode: render the first frame, then wait for Play
constexpr uint32_t kOpenFlags = kFlagCap30 | kFlagPreroll;

struct Packet
{
    uint32_t magic;
    uint32_t kind;
    uint32_t mode;    // Open: Mode; Buffers: Transport
    uint32_t decoder; // Open: Decoder asked; Ready: DecoderGpu or DecoderCpu, the one used
    uint32_t width;   // Open: output; Ready: the video's; Buffers: each buffer's
    uint32_t height;
    uint32_t index;   // Release, Frame: buffer or slot; Buffers: their count
    uint32_t flags;   // Open: kFlag*
    uint32_t device;  // Open: the render node's minor (Play), else 0
    uint32_t fourcc;  // Buffers
    uint32_t stride;  // Buffers: bytes per row
    uint32_t offset;  // Buffers: bytes before the first row
    uint32_t code;    // Ready: Codec; Error: ErrorCode
    uint32_t fpsMilli; // Ready: frames a second times 1000, 0 when unknown
    uint64_t modifier; // Buffers: the DRM format modifier (0, linear, for a memfd)
    int64_t timeUs;    // Open: start position; Ready: duration (0 unknown); Frame: its time
};
static_assert(sizeof(Packet) == 72, "the wire size is fixed");

// A packet of `kind` with the magic set and everything else zero.
Packet make(Kind kind);

// Whether a packet received by the player (from Isla), carrying `fds` fds,
// is well formed. State (Open first, once) is the receiver's to check.
bool checkForPlayer(const Packet &p, int fds);
// Whether a packet received by Isla (from the player) is well formed.
// Buffers' size against Open's, a Frame's index against the count and the
// fds' kinds (dmabuf, sync_file, sealed memfd) are Isla's to check too.
bool checkForIsla(const Packet &p, int fds);

// One packet with up to kMaxFds fds; false when not all of it went out.
bool send(int sock, const Packet &p, const int *fds, int count);

enum class Received { Packet, Again, Closed, Malformed };
// One datagram. Packet: `*p` and `fds[0..*count)` (close-on-exec) are the
// caller's. Malformed (wrong size, truncated, more than kMaxFds fds, other
// control data): every fd it carried is already closed. Again: nothing
// waiting (MSG_DONTWAIT). Closed: the peer hung up. No check of the
// fields: that is checkForPlayer's or checkForIsla's.
Received receive(int sock, Packet *p, int *fds, int *count, bool wait);

// The fd kinds Isla accepts from the player (Linux).
bool isDmabuf(int fd);
bool isSyncFile(int fd);
// A memfd sealed against shrinking (so a mapping never faults) of at least
// `bytes`.
bool isSealedMemfd(int fd, uint64_t bytes);

} // namespace wallproto
