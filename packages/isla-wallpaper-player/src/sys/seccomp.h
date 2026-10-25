// The player's seccomp filter, installed before it reads any packet.
#pragma once

namespace player {

// Installs the filter on this (still the only) thread; false when the
// kernel refused it (the player then exits: it never runs unfiltered).
bool installSeccomp();

} // namespace player
