// The player's own resource limits: no real-time priority, no core dump.
#include "limits.h"

#include "../core/log.h"

#include <sys/resource.h>

namespace player {

namespace {

bool cap(int resource, rlim_t limit)
{
    const rlimit value = {limit, limit};
    return setrlimit(resource, &value) == 0;
}

} // namespace

bool installLimits()
{
    const bool ok = cap(RLIMIT_RTPRIO, 0) && cap(RLIMIT_CORE, 0);
    if (!ok)
        logLine("resource limits not installed");
    return ok;
}

} // namespace player
