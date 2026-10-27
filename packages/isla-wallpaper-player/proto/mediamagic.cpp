// MediaMagic: the magic bytes of ISO-BMFF (its ftyp brands, a video's or AVIF's), EBML (DocType webm or matroska), PNG, JPEG, GIF and WebP.
#include "mediamagic.h"

#include <cstdint>
#include <cstring>

namespace {

uint32_t be32(const unsigned char *b)
{
    return (uint32_t(b[0]) << 24) | (uint32_t(b[1]) << 16) | (uint32_t(b[2]) << 8) | uint32_t(b[3]);
}

bool brandIn(const unsigned char *brand, const char *const *list, int count)
{
    for (int i = 0; i < count; i++)
        if (std::memcmp(brand, list[i], 4) == 0)
            return true;
    return false;
}

// `ftyp` first, a sane box size, and a major brand mp4 and mov files use,
// or AVIF's (and HEIF's mif1, which AVIF stills may carry).
MediaMagic::Kind isoBmff(const unsigned char *b, int n)
{
    static const char *const video[] = {"isom", "iso2", "iso3", "iso4", "iso5", "iso6", "mp41", "mp42",
                                        "avc1", "hvc1", "av01", "M4V ", "dash", "MSNV", "qt  "};
    static const char *const avif[] = {"avif", "avis", "mif1"};
    if (n < 16 || std::memcmp(b + 4, "ftyp", 4) != 0)
        return MediaMagic::Kind::None;
    const uint32_t size = be32(b);
    if (size < 16 || size > 256)
        return MediaMagic::Kind::None;
    if (brandIn(b + 8, video, int(sizeof video / sizeof *video)))
        return MediaMagic::Kind::Video;
    if (brandIn(b + 8, avif, int(sizeof avif / sizeof *avif)))
        return MediaMagic::Kind::Avif;
    return MediaMagic::Kind::None;
}

// The EBML header, then its DocType element (0x4282) with a one byte size
// and "webm" or "matroska" in the first 64 bytes.
bool ebml(const unsigned char *b, int n)
{
    static const unsigned char magic[] = {0x1a, 0x45, 0xdf, 0xa3};
    if (n < 8 || std::memcmp(b, magic, 4) != 0)
        return false;
    for (int i = 4; i + 3 < n; i++) {
        if (b[i] != 0x42 || b[i + 1] != 0x82 || (b[i + 2] & 0x80) == 0)
            continue;
        const int len = b[i + 2] & 0x7f;
        const unsigned char *s = b + i + 3;
        if (i + 3 + len > n)
            return false;
        return (len == 4 && std::memcmp(s, "webm", 4) == 0) || (len == 8 && std::memcmp(s, "matroska", 8) == 0);
    }
    return false;
}

bool starts(const unsigned char *b, int n, const char *magic, int len)
{
    return n >= len && std::memcmp(b, magic, size_t(len)) == 0;
}

} // namespace

namespace MediaMagic {

Kind sniff(const unsigned char *b, int n)
{
    if (starts(b, n, "\x89PNG\r\n\x1a\n", 8))
        return Kind::Png;
    if (starts(b, n, "\xff\xd8\xff", 3))
        return Kind::Jpeg;
    if (starts(b, n, "GIF87a", 6) || starts(b, n, "GIF89a", 6))
        return Kind::Gif;
    if (n >= 12 && std::memcmp(b, "RIFF", 4) == 0 && std::memcmp(b + 8, "WEBP", 4) == 0)
        return Kind::Webp;
    if (ebml(b, n))
        return Kind::Video;
    return isoBmff(b, n);
}

} // namespace MediaMagic
