// The fuzz harness's targets beside the Session one: real fds through receive(), and Isla's intake machines; every one reads the same input.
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

} // namespace fuzz
