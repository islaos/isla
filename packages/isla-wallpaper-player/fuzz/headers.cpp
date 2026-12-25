// The fuzz harness's header targets: the input as a file in a memfd through pictureHeader and animatedWebp, as View reads it (the fd's offset never moves); and its first 64 bytes through MediaMagic::sniff, the island's one parse of a file's bytes, against the magic each kind needs.
#include "../src/media/header.h"
#include "mediamagic.h"
#include "targets.h"

#include <algorithm>
#include <cstring>
#include <sys/mman.h>
#include <unistd.h>
#include <vector>

namespace fuzz {

void pictureHeaders(const uint8_t *data, size_t size)
{
    // Only inputs with a picture's magic cost a memfd.
    const bool picture = size >= 4
                         && (std::memcmp(data, "\x89PNG", 4) == 0 || std::memcmp(data, "GIF8", 4) == 0
                             || std::memcmp(data, "RIFF", 4) == 0 || std::memcmp(data, "\xff\xd8\xff", 3) == 0);
    if (!picture)
        return;
    const int fd = memfd_create("fuzz-picture", MFD_CLOEXEC);
    require(fd >= 0 && write(fd, data, size) == ssize_t(size) && lseek(fd, 0, SEEK_SET) == 0);
    player::pictureHeader(fd);
    player::animatedWebp(fd);
    require(lseek(fd, 0, SEEK_CUR) == 0);
    close(fd);
}

void mediaMagic(const uint8_t *data, size_t size)
{
    // Exactly the bytes sniff is given, on the heap: ASan sees any read past them.
    const int n = int(std::min<size_t>(size, 64));
    const std::vector<unsigned char> head(data, data + n);
    const auto starts
        = [&](const char *magic, int len) { return n >= len && std::memcmp(head.data(), magic, size_t(len)) == 0; };
    using MediaMagic::Kind;
    const Kind k = MediaMagic::sniff(head.data(), n);
    require((k == Kind::Png) == starts("\x89PNG\r\n\x1a\n", 8));
    require(k != Kind::Jpeg || starts("\xff\xd8\xff", 3));
    require(k != Kind::Gif || starts("GIF87a", 6) || starts("GIF89a", 6));
    require(k != Kind::Webp || (starts("RIFF", 4) && std::memcmp(head.data() + 8, "WEBP", 4) == 0));
    require(k != Kind::Avif || (n >= 16 && std::memcmp(head.data() + 4, "ftyp", 4) == 0));
    require(k != Kind::Video || starts("\x1a\x45\xdf\xa3", 4)
            || (n >= 16 && std::memcmp(head.data() + 4, "ftyp", 4) == 0));
    require(MediaMagic::picture(k) == (k != Kind::None && k != Kind::Video));
}

} // namespace fuzz
