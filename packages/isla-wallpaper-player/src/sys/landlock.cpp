// The player's Landlock ruleset: the video fd cannot be reopened writable through /proc/self/fd, and nothing outside /tmp and /dev is written.
#include "landlock.h"

#include "../core/log.h"

#include <cerrno>
#include <cstdint>
#include <fcntl.h>
#include <linux/landlock.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <unistd.h>

namespace player {

namespace {

int createRuleset(const landlock_ruleset_attr *attr, size_t size, uint32_t flags)
{
    return int(syscall(SYS_landlock_create_ruleset, attr, size, flags));
}

// Every write-like access the running kernel's ABI knows.
uint64_t writeAccesses(int abi)
{
    uint64_t a = LANDLOCK_ACCESS_FS_WRITE_FILE | LANDLOCK_ACCESS_FS_REMOVE_DIR | LANDLOCK_ACCESS_FS_REMOVE_FILE
                 | LANDLOCK_ACCESS_FS_MAKE_CHAR | LANDLOCK_ACCESS_FS_MAKE_DIR | LANDLOCK_ACCESS_FS_MAKE_REG
                 | LANDLOCK_ACCESS_FS_MAKE_SOCK | LANDLOCK_ACCESS_FS_MAKE_FIFO | LANDLOCK_ACCESS_FS_MAKE_BLOCK
                 | LANDLOCK_ACCESS_FS_MAKE_SYM;
    if (abi >= 2)
        a |= LANDLOCK_ACCESS_FS_REFER;
    if (abi >= 3)
        a |= LANDLOCK_ACCESS_FS_TRUNCATE;
    return a;
}

// Allows `access` beneath `path`; a path that does not exist is skipped.
bool allow(int ruleset, const char *path, uint64_t access)
{
    const int fd = open(path, O_PATH | O_CLOEXEC);
    if (fd < 0)
        return true;
    landlock_path_beneath_attr rule = {access, fd};
    const bool ok = syscall(SYS_landlock_add_rule, ruleset, LANDLOCK_RULE_PATH_BENEATH, &rule, 0) == 0;
    close(fd);
    return ok;
}

} // namespace

Landlock installLandlock()
{
    const int abi = createRuleset(nullptr, 0, LANDLOCK_CREATE_RULESET_VERSION);
    const int err = errno;
    if (abi < 3) {
        if (abi < 0)
            logLine("landlock unavailable (%s)", err == ENOSYS ? "ENOSYS" : err == EOPNOTSUPP ? "disabled" : "error");
        else
            logLine("landlock ABI %d, the player needs 3 (Linux 6.2)", abi);
        return abi < 0 && err != ENOSYS && err != EOPNOTSUPP ? Landlock::Failed : Landlock::Unsupported;
    }
    const uint64_t handled = writeAccesses(abi);
    landlock_ruleset_attr attr = {};
    attr.handled_access_fs = handled;
    size_t size = sizeof(attr.handled_access_fs) + sizeof(attr.handled_access_net);
    if (abi >= 6) {
        // No connecting to abstract sockets or signalling outside the player.
        attr.scoped = LANDLOCK_SCOPE_ABSTRACT_UNIX_SOCKET | LANDLOCK_SCOPE_SIGNAL;
        size = sizeof attr;
    }
    const int ruleset = createRuleset(&attr, size, 0);
    if (ruleset < 0)
        return Landlock::Failed;
    // /tmp is the sandbox's own tmpfs; under /dev only opening device
    // nodes for writing (the GPU's).
    const bool ok = allow(ruleset, "/tmp", handled)
                    && allow(ruleset, "/dev", LANDLOCK_ACCESS_FS_WRITE_FILE | LANDLOCK_ACCESS_FS_TRUNCATE)
                    && prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) == 0
                    && syscall(SYS_landlock_restrict_self, ruleset, 0) == 0;
    close(ruleset);
    if (!ok)
        logLine("landlock ruleset not applied");
    return ok ? Landlock::Applied : Landlock::Failed;
}

} // namespace player
