// MediaMagic: what a file's first bytes say it is (an ISO-BMFF or Matroska video, or a PNG, JPEG, GIF, WebP or AVIF picture), without parsing further.
#pragma once

namespace MediaMagic {

enum class Kind { None, Video, Png, Jpeg, Gif, Webp, Avif };

// `n` bytes from the file's start (64 are enough for every kind).
Kind sniff(const unsigned char *b, int n);
inline bool picture(Kind k)
{
    return k != Kind::None && k != Kind::Video;
}

} // namespace MediaMagic
