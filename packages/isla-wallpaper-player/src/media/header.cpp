// Picture headers: the size a PNG, GIF, WebP or JPEG names, read by bounded preads (a JPEG's markers walked to its scan, an extended WebP's chunks walked to their own sizes), and a WebP's animation flag.
#include "header.h"

#include <cstring>
#include <unistd.h>

namespace player {

namespace {

// A JPEG's segments and an extended WebP's chunks walked at most (past
// that, the decoder's pixel cap alone holds).
constexpr int kMaxJpegSegments = 1024;
constexpr int kMaxWebpChunks = 1024;

uint32_t be16(const uint8_t *p)
{
    return uint32_t(p[0]) << 8 | p[1];
}

uint32_t be32(const uint8_t *p)
{
    return be16(p) << 16 | be16(p + 2);
}

uint32_t le16(const uint8_t *p)
{
    return uint32_t(p[1]) << 8 | p[0];
}

uint32_t le24(const uint8_t *p)
{
    return uint32_t(p[2]) << 16 | le16(p);
}

bool readAt(int fd, uint8_t *buffer, size_t size, off_t at)
{
    return pread(fd, buffer, size, at) == ssize_t(size);
}

// A WebP chunk's own size (`c`: its fourcc, `got` bytes read from there):
// a lossy frame's 14 bit sides, a lossless one's 14 bit sides minus one,
// the extended canvas' or an animation frame's 24 bit sides minus one.
Size chunkSize(const uint8_t *c, ssize_t got)
{
    Size s;
    if (got >= 18 && std::memcmp(c, "VP8 ", 4) == 0 && c[11] == 0x9d && c[12] == 0x01 && c[13] == 0x2a) {
        s.width = le16(c + 14) & 0x3fff;
        s.height = le16(c + 16) & 0x3fff;
    } else if (got >= 13 && std::memcmp(c, "VP8L", 4) == 0 && c[8] == 0x2f) {
        const uint32_t bits = le16(c + 9) | uint32_t(le16(c + 11)) << 16;
        s.width = (bits & 0x3fff) + 1;
        s.height = ((bits >> 14) & 0x3fff) + 1;
    } else if (got >= 18 && std::memcmp(c, "VP8X", 4) == 0) {
        s.width = le24(c + 12) + 1;
        s.height = le24(c + 15) + 1;
    } else if (got >= 20 && std::memcmp(c, "ANMF", 4) == 0) {
        s.width = le24(c + 14) + 1;
        s.height = le24(c + 17) + 1;
    }
    return s;
}

// The chunks from VP8X on (each skipped by its own length, as FFmpeg
// does), an animation frame's descended into: FFmpeg decodes an image
// chunk at its own size, not the canvas'.
const char *webpChunks(int fd)
{
    off_t at = 12;
    for (int i = 0; i < kMaxWebpChunks; i++) {
        uint8_t c[24];
        const ssize_t got = pread(fd, c, sizeof c, at);
        if (got < 8)
            return nullptr;
        const Size s = chunkSize(c, got);
        if (pictureTooLarge(s.width, s.height))
            return "an image chunk names a size above the caps";
        const uint32_t bytes = le16(c + 4) | uint32_t(le16(c + 6)) << 16;
        // ANMF: its 16 byte frame header, then its own image chunks.
        at += 8 + (std::memcmp(c, "ANMF", 4) == 0 ? 16 : off_t(bytes) + (bytes & 1));
    }
    return nullptr;
}

// SOF5 to SOF15 (FFmpeg skips them) and JPG and JPGn (FFmpeg reads inside
// them, and SOF48 is JPEG-LS): a size there or after is not the one read.
bool doubtfulMarker(uint8_t marker)
{
    return (marker >= 0xc5 && marker <= 0xcf && marker != 0xcc) || (marker >= 0xf0 && marker <= 0xfd);
}

// After SOI: segment by segment to the scan. The one SOF0 to SOF3 gives
// the size (height, then width); a second frame header or a doubtful
// marker refuses.
PictureHeader jpeg(int fd)
{
    PictureHeader h;
    bool framed = false;
    off_t at = 2;
    for (int i = 0; i < kMaxJpegSegments; i++) {
        uint8_t m[9];
        if (!readAt(fd, m, 4, at) || m[0] != 0xff)
            return h;
        if (m[1] == 0xff) { // fill byte
            at++;
            continue;
        }
        if (m[1] == 0x01 || (m[1] >= 0xd0 && m[1] <= 0xd7)) { // no length
            at += 2;
            continue;
        }
        if (doubtfulMarker(m[1]) || (framed && m[1] >= 0xc0 && m[1] <= 0xc3)) {
            h.refusal = "a frame header FFmpeg may read differently";
            return h;
        }
        if (m[1] >= 0xc0 && m[1] <= 0xc3) {
            if (!readAt(fd, m, sizeof m, at))
                return h;
            h.size = {be16(m + 7), be16(m + 5)};
            framed = true;
        }
        if (m[1] == 0xd9 || m[1] == 0xda || be16(m + 2) < 2) // the end, the scan, or broken
            return h;
        at += 2 + off_t(be16(m + 2));
    }
    return h;
}

} // namespace

PictureHeader pictureHeader(int fd)
{
    PictureHeader r;
    uint8_t h[32] = {};
    const ssize_t got = pread(fd, h, sizeof h, 0);
    if (got >= 24 && std::memcmp(h, "\x89PNG\r\n\x1a\n", 8) == 0 && std::memcmp(h + 12, "IHDR", 4) == 0)
        r.size = {be32(h + 16), be32(h + 20)};
    else if (got >= 10 && (std::memcmp(h, "GIF87a", 6) == 0 || std::memcmp(h, "GIF89a", 6) == 0))
        r.size = {le16(h + 6), le16(h + 8)};
    else if (got >= 30 && std::memcmp(h, "RIFF", 4) == 0 && std::memcmp(h + 8, "WEBP", 4) == 0) {
        r.size = chunkSize(h + 12, got - 12);
        r.refusal = std::memcmp(h + 12, "VP8X", 4) == 0 ? webpChunks(fd) : nullptr;
    } else if (got >= 3 && h[0] == 0xff && h[1] == 0xd8 && h[2] == 0xff)
        return jpeg(fd);
    return r;
}

bool animatedWebp(int fd)
{
    uint8_t h[21] = {};
    // VP8X's flags byte follows its chunk size; 0x02 is "animation".
    return readAt(fd, h, sizeof h, 0) && std::memcmp(h, "RIFF", 4) == 0 && std::memcmp(h + 8, "WEBPVP8X", 8) == 0
           && (h[20] & 0x02) != 0;
}

} // namespace player
