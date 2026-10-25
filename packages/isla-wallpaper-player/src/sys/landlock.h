// The player's Landlock ruleset: no writing, truncating, creating or removing files outside /tmp, and no writes but to device nodes under /dev.
#pragma once

namespace player {

enum class Landlock { Applied, Unsupported, Failed };

// Applies the ruleset to this (still the only) thread and its future
// threads; sets no_new_privs. Fails closed: a kernel without Landlock, or
// with an ABI below 3 (no truncate right, so /proc/self/fd/N opened with
// O_TRUNC would still truncate the video), is Unsupported, and the player
// sends ErrorKernel and exits; a ruleset the kernel refused is Failed.
Landlock installLandlock();

} // namespace player
