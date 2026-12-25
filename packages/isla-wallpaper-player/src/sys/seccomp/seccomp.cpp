// The player's own seccomp filter (libseccomp), installed first thing in main: no exec, no fork, no network, no kernel attack surface it never needs.
#include "seccomp.h"

#include "../../core/log.h"
#include "denied.h"

#include <cerrno>
#include <cstring>
#include <linux/fs.h>
#include <linux/fsverity.h>
#include <sched.h>
#include <seccomp.h>
#include <sys/socket.h>

namespace player {

namespace {

bool deny(scmp_filter_ctx ctx, const char *name)
{
    int nr = seccomp_syscall_resolve_name(name);
    for (const Numbered &n : kNewer)
        if (nr == __NR_SCMP_ERROR && std::strcmp(n.name, name) == 0)
            nr = n.nr;
    if (nr == __NR_SCMP_ERROR) {
        for (const char *legacy : kArchSpecific)
            if (std::strcmp(legacy, name) == 0)
                return true; // another architecture's call, not callable here
        logLine("seccomp: unknown syscall name in the deny list");
        return false;
    }
    return seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), nr, 0) == 0;
}

// ioctl requests that change a file's inode: the flags (chattr, both word
// sizes), the extended flags and fs-verity's enable (which makes the file
// permanently read only). Compared on the low 32 bits: the kernel takes an
// unsigned int, so a request with high bits set must not slip past.
bool addIoctlRules(scmp_filter_ctx ctx)
{
    constexpr unsigned kRequests[] = {FS_IOC_SETFLAGS, FS_IOC32_SETFLAGS, FS_IOC_FSSETXATTR, FS_IOC_ENABLE_VERITY};
    for (const unsigned request : kRequests)
        if (seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), SCMP_SYS(ioctl), 1,
                             SCMP_A1(SCMP_CMP_MASKED_EQ, 0xffffffffu, request))
            != 0)
            return false;
    return true;
}

// Threads only: clone without CLONE_THREAD (a fork) fails; clone3 says
// ENOSYS, so glibc falls back to clone, whose flags a filter can read.
// Sockets: AF_UNIX only. personality: only the query (0xffffffff);
// nothing in the player sets one (strace of Play, NVDEC included, and
// Preview).
bool addArgumentRules(scmp_filter_ctx ctx)
{
    return addIoctlRules(ctx)
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), SCMP_SYS(clone), 1,
                               SCMP_A0(SCMP_CMP_MASKED_EQ, CLONE_THREAD, 0))
                  == 0
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(ENOSYS), SCMP_SYS(clone3), 0) == 0
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EAFNOSUPPORT), SCMP_SYS(socket), 1, SCMP_A0(SCMP_CMP_NE, AF_UNIX, 0))
                  == 0
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EAFNOSUPPORT), SCMP_SYS(socketpair), 1,
                               SCMP_A0(SCMP_CMP_NE, AF_UNIX, 0))
                  == 0
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), SCMP_SYS(personality), 1,
                               SCMP_A0(SCMP_CMP_NE, 0xffffffffu, 0))
                  == 0;
}

} // namespace

bool installSeccomp()
{
    // Everything else allowed; another architecture's syscalls kill
    // (libseccomp's default), and no_new_privs comes with the filter.
    // TSYNC: every thread gets the filter (main runs it before any thread
    // exists; this keeps it true if that ever changes).
    scmp_filter_ctx ctx = seccomp_init(SCMP_ACT_ALLOW);
    if (!ctx)
        return false;
    bool ok = seccomp_attr_set(ctx, SCMP_FLTATR_CTL_TSYNC, 1) == 0 && addArgumentRules(ctx);
    for (const char *name : kDenied)
        ok = ok && deny(ctx, name);
    ok = ok && seccomp_load(ctx) == 0;
    seccomp_release(ctx);
    if (!ok)
        logLine("seccomp filter not installed");
    return ok;
}

} // namespace player
