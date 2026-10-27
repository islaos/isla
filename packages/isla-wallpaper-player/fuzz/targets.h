// The fuzz harness's targets beside the Session one: real fds through receive(), Isla's intake machines, View's picture header reader, MediaMagic, and the memfd and buffer checks; every one reads the same input.
#pragma once

#include <cstddef>
#include <cstdint>
#include <cstdlib>

namespace fuzz {

inline void require(bool ok)
{
    if (!ok)
        std::abort();
}

// Real fds (memfds, eventfds, pipe ends) sent over a socketpair into
// wallproto::receive, any count and length: none leaks on any path.
void fdPassing(const uint8_t *data, size_t size);
// PlayIntake and SoftIntake driven by packet sequences, checked against
// their rules (one dmabuf Buffers, memfd only after the Fallback, fenced
// dmabuf frames, the rate cap).
void intakes(const uint8_t *data, size_t size);
// View's picture header reader on the input as a file (a picture's magic
// first): bounded reads, no overrun, the fd's offset untouched.
void pictureHeaders(const uint8_t *data, size_t size);
// MediaMagic::sniff on the input's first 64 bytes: no read past them,
// and each kind only with its magic.
void mediaMagic(const uint8_t *data, size_t size);
// Real memfds (sizes, seals, hugetlb when there) through isSealedMemfd,
// isFrozenMemfd and buffersFit (Layout::from's check, Exact and Within).
void memfds(const uint8_t *data, size_t size);

} // namespace fuzz
