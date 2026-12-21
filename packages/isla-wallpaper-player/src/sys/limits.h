// The player's own resource limits, applied beside Landlock whether or not the scope came up.
#pragma once

namespace player {

// No real-time priority and no core dump (a core would write the decoded
// file's memory, and a real-time thread can starve the island's). false
// when the kernel refused. The memory and task caps stay the scope's:
// NVDEC's address space has no useful RLIMIT_AS, and RLIMIT_NPROC counts
// every task of the user outside a user namespace.
bool installLimits();

} // namespace player
