// The player's own seccomp filter (libseccomp), installed first thing in main: no exec, no fork, no network, no kernel attack surface it never needs.
#include "seccomp.h"

#include "../core/log.h"

#include <cerrno>
#include <cstring>
#include <linux/fs.h>
#include <linux/fsverity.h>
#include <sched.h>
#include <seccomp.h>
#include <sys/socket.h>

namespace player {

namespace {

// Denied outright with EPERM: debugging other processes, BPF, perf,
// userfaultfd, io_uring, the keyring, mounts and namespaces, kexec,
// kernel modules, exec, fork's own syscalls, and what kernel exploits
// spray or probe with (System V messages, extended attributes, the LDT,
// the kernel log, vmsplice, file handles), and what a file's owner can
// still change through the read only video fd, which Landlock has no right
// for: its mode, group, times and extended attributes (setxattr above,
// removal here), plus System V shared memory, which no scope caps. The
// inode flag and fs-verity ioctls are in addArgumentRules.
constexpr const char *kDenied[] = {
    "ptrace",       "process_vm_readv", "process_vm_writev", "bpf",               "perf_event_open",
    "userfaultfd",  "io_uring_setup",   "io_uring_enter",    "io_uring_register", "keyctl",
    "add_key",      "request_key",      "mount",             "umount2",           "pivot_root",
    "setns",        "unshare",          "kexec_load",        "kexec_file_load",   "init_module",
    "finit_module", "delete_module",    "execve",            "execveat",          "fork",
    "vfork",        "fsopen",           "fsconfig",          "fsmount",           "move_mount",
    "open_tree",    "mount_setattr",    "msgget",            "msgsnd",            "msgrcv",
    "msgctl",       "setxattr",         "lsetxattr",         "fsetxattr",         "setxattrat",
    "modify_ldt",   "syslog",           "vmsplice",          "name_to_handle_at", "open_by_handle_at",
    "open_tree_attr", "chmod",          "fchmod",            "fchmodat",          "fchmodat2",
    "chown",        "fchown",           "lchown",            "fchownat",          "chown32",
    "fchown32",     "lchown32",         "utime",             "utimes",            "futimesat",
    "utimensat",    "utimensat_time64", "removexattr",       "lremovexattr",      "fremovexattr",
    "removexattrat", "shmget",          "shmat",             "shmctl",          "file_setattr",
    "file_getattr",
};

// Names that only some architectures have (legacy or 32 bit calls, the LDT):
// absent from the native table they cannot be called here, so skipping them
// is right. Any other name no table knows is a bug, and setup fails.
constexpr const char *kArchSpecific[] = {
    "chmod",  "chown",   "lchown",           "chown32",    "fchown32", "lchown32", "utime",
    "utimes", "futimesat", "utimensat_time64", "fork",       "vfork",    "modify_ldt",
};

// Syscalls newer than an older libseccomp's table, by their number (the
// same on every architecture): without it a name the library does not
// know would be skipped as "not callable" while the kernel runs it.
struct Numbered {
    const char *name;
    int nr;
};
constexpr Numbered kNewer[] = {{"fchmodat2", 452}, {"setxattrat", 463}, {"removexattrat", 466},
                              {"open_tree_attr", 467}, {"file_getattr", 468}, {"file_setattr", 469}};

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
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EAFNOSUPPORT), SCMP_SYS(socket), 1,
                               SCMP_A0(SCMP_CMP_NE, AF_UNIX))
                   == 0
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EAFNOSUPPORT), SCMP_SYS(socketpair), 1,
                               SCMP_A0(SCMP_CMP_NE, AF_UNIX))
                   == 0
           && seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), SCMP_SYS(personality), 1,
                               SCMP_A0(SCMP_CMP_NE, 0xffffffffu))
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
