// Picture headers read before libavformat or any decoder sees the file: a picture's size (PNG, JPEG, GIF, WebP), so View refuses an honest bomb untouched, the headers FFmpeg could read differently, and whether a WebP is animated.
#pragma once

#include "../core/policy.h"

namespace player {

// What the header of the picture in `fd` names, read with pread (the fd's
// offset does not move). `size` 0x0 when the format is none of those four
// or the header is cut short. `refusal` (why, for the log) when the header
// is one the decoder may read another size from: a JPEG frame header
// other than the first SOF0 to SOF3 before its scan (FFmpeg skips SOF5 to
// SOF15 and looks inside JPG and JPGn segments), or an extended WebP whose
// image chunks (the still's, an animation frame's) name a size above
// View's caps whatever its canvas says. The decoder's own pixel cap
// (options.cpp) holds for what no header shows.
struct PictureHeader
{
    Size size;
    const char *refusal = nullptr;
};
PictureHeader pictureHeader(int fd);

// Whether the file is an animated WebP (an extended header with its
// animation flag): its demuxer cannot seek, so Watch loops it by opening
// the file again.
bool animatedWebp(int fd);

} // namespace player
