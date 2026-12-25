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

// View's and Export's caps: a source above either is refused before
// decoding (ErrorTooLarge, decompression bombs included); View's decoded
// buffer holds at most kMaxViewPixels (7680x4320), larger sources scaled
// to fit; Export's holds the source at its own size, never scaled.
constexpr uint32_t kMaxImageSide = 16384;
constexpr uint64_t kMaxImagePixels = 64000000;
constexpr uint64_t kMaxViewPixels = 33177600;
// Watch's controls: speed in permille, the audio delay either way.
constexpr uint32_t kMinSpeed = 250;
constexpr uint32_t kMaxSpeed = 2000;
constexpr int64_t kMaxAudioDelayUs = 2000000;
// Watch's sound: s16le, 48000 Hz, 2 channels interleaved, raw (no header).
constexpr uint32_t kPcmRate = 48000;
constexpr uint32_t kPcmChannels = 2;

// A memfd's rows from the software renderer (Preview, Still, View): a
// row of 4 byte pixels rounded up to 64 bytes.
constexpr uint32_t softStride(uint32_t width)
{
    return (width * 4 + 63) / 64 * 64;
}

// DRM fourccs: R, G, B, A bytes in memory (GL_RGBA8), and R, G, B, X.
constexpr uint32_t kAbgr8888 = 0x34324241; // "AB24"
constexpr uint32_t kXbgr8888 = 0x34324258; // "XB24"

enum Kind : uint32_t {
    // Isla to the player.
    Open
    = 1, // + 1 fd, the video, read only (+ a pipe's write end in Watch with kFlagAudio); mode, decoder, size, flags, device, timeUs
    Play = 2,     // Play and Watch: play (after a preroll)
    Release = 3,  // index: Isla no longer reads that buffer; + 0 or 1 fd, a sync_file its reads signal
    Fallback = 4, // the dmabufs did not import: send Play's frames through a memfd
    Quit = 5,     // exit now
    Control = 6,  // Watch, after Ready: code (ControlCode), index, timeUs
    // The player to Isla.
    Ready
    = 32, // the video: width, height (its own), code (Codec), decoder used, fpsMilli, timeUs (duration), flags (kReady*)
    Buffers = 33,  // mode (Transport), width, height, stride, offset, fourcc, modifier, index (count); + the fds
    Frame = 34,    // index: buffer or slot to show; timeUs: its time; + 0 or 1 fd, a sync_file its render signals
    Error = 35,    // code (ErrorCode); the player exits after it
    Position = 36, // Watch: code (PlayState), timeUs (the position)
};

// Open's mode. Play: live, looping, at the output's size, GL on `device`,
// frames through the dmabuf pool. Preview: the first 2 s at most at up to
// 30 fps, decoded once on the processor into a memfd's slots, then shown
// again from them in a loop. Still: one frame into a one-slot memfd, then
// the player exits. View: a picture decoded once on the processor into a
// one-slot memfd fitted inside the box, then the player exits. Watch: a
// video (or an animated picture) as Play, fitted inside the box, with
// controls, positions and optional sound. Export: View's picture (its
// first frame) at its own size, upright, with its alpha (AB24, straight)
// and no checkerboard, no box (width and height 0), then the player
// exits. Preview, Still, View and Export never touch a GPU.
enum Mode : uint32_t { ModePlay = 1, ModePreview = 2, ModeStill = 3, ModeView = 4, ModeWatch = 5, ModeExport = 6 };
enum Decoder : uint32_t { DecoderAuto = 0, DecoderGpu = 1, DecoderCpu = 2 };
enum Transport : uint32_t { TransportDmabuf = 1, TransportMemfd = 2 };
// AVIF reports CodecAv1 with kReadyImage.
enum Codec : uint32_t {
    CodecH264 = 1,
    CodecHevc = 2,
    CodecVp8 = 3,
    CodecVp9 = 4,
    CodecAv1 = 5,
    CodecPng = 6,
    CodecJpeg = 7,
    CodecWebp = 8,
    CodecGif = 9,
};
enum ErrorCode : uint32_t {
    ErrorNotVideo = 1,       // no video track (View: not a picture), or a container the whitelist refuses
    ErrorTooLarge = 2,       // above 7680x4320, 240 fps or 6 h (View: kMaxImageSide or kMaxImagePixels)
    ErrorUnsupported = 3,    // a codec off the allowlist
    ErrorDecodeFailed = 4,   // the file is damaged or the decoder gave up
    ErrorGpuUnavailable = 5, // no EGL device, context or dmabuf export
    ErrorInternal = 6,       // anything else (a bad packet from Isla included)
    ErrorKernel = 7,         // no Landlock with truncation (ABI 3, Linux 6.2): the player will not run
};

// Watch's controls (Control.code) and what each reads.
enum ControlCode : uint32_t {
    ControlPause = 1,
    ControlResume = 2,
    ControlSeek = 3,       // timeUs in [0, kMaxTimeUs]
    ControlSpeed = 4,      // index: permille, kMinSpeed to kMaxSpeed (pitch kept)
    ControlLoop = 5,       // index: 0 or 1
    ControlAudioDelay = 6, // timeUs in [-kMaxAudioDelayUs, kMaxAudioDelayUs]: mpv's audio-delay
};
// Watch's Position.code.
enum PlayState : uint32_t { StatePlaying = 1, StatePaused = 2, StateEnded = 3, StateSeeked = 4 };

// Open's flags.
constexpr uint32_t kFlagCap30 = 1u << 0;   // render at most about 30 fps (frames skipped, not retimed)
constexpr uint32_t kFlagPreroll = 1u << 1; // Play and Watch: render the first frame, then wait for Play
constexpr uint32_t kFlagAudio = 1u << 2;   // Watch: Open carries a 2nd fd, a pipe's write end, for PCM
constexpr uint32_t kFlagLoop = 1u << 3;    // Watch: start looping
constexpr uint32_t kOpenFlags = kFlagCap30 | kFlagPreroll | kFlagAudio | kFlagLoop;

// Ready's flags.
constexpr uint32_t kReadyImage = 1u << 0;    // the source is a picture (still or animated)
constexpr uint32_t kReadyAnimated = 1u << 1; // more than one frame (GIF, animated WebP)
constexpr uint32_t kReadyAudio = 1u << 2;    // Watch: an audio track plays into the pipe
constexpr uint32_t kReadyFlags = kReadyImage | kReadyAnimated | kReadyAudio;

struct Packet
{
    uint32_t magic;
    uint32_t kind;
    uint32_t mode;    // Open: Mode; Buffers: Transport
    uint32_t decoder; // Open: Decoder asked; Ready: DecoderGpu or DecoderCpu, the one used
    uint32_t width;   // Open: output (View, Watch: the box; Export: 0); Ready: the video's; Buffers: each buffer's
    uint32_t height;
    uint32_t index;    // Release, Frame: buffer or slot; Buffers: their count; Control: speed or loop
    uint32_t flags;    // Open: kFlag*; Ready: kReady*
    uint32_t device;   // Open: the render node's minor (Play, Watch), else 0
    uint32_t fourcc;   // Buffers
    uint32_t stride;   // Buffers: bytes per row
    uint32_t offset;   // Buffers: bytes before the first row
    uint32_t code;     // Ready: Codec; Error: ErrorCode; Control: ControlCode; Position: PlayState
    uint32_t fpsMilli; // Ready: frames a second times 1000, 0 when unknown
    uint64_t modifier; // Buffers: the DRM format modifier (0, linear, for a memfd)
    int64_t
        timeUs; // Open: start position; Ready: duration (0 unknown); Frame: its time; Control: seek or delay; Position: the position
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
// `bytes`, on tmpfs (a hugetlbfs one faults when its pages run out).
bool isSealedMemfd(int fd, uint64_t bytes);
// The same, sealed against writes too: View's and Export's one frame,
// drawn before it was sent, so what Isla maps cannot change under it.
bool isFrozenMemfd(int fd, uint64_t bytes);
// A checked Buffers packet `p` with its `count` fds against the size Isla
// asked: equal to it, or with `within` 1x1 up to it (View, Watch); its
// fds dmabufs at least as large as their rows (whatever the tiling), or
// sealed memfds holding every slot. Isla's Layout::from.
bool buffersFit(const Packet &p, const int *fds, int count, uint32_t width, uint32_t height, bool within);

} // namespace wallproto
