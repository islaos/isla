// The player's own seccomp filter (libseccomp), installed first thing in main: no exec, no fork, no network, no kernel attack surface it never needs.
#include "seccomp.h"

#include "../core/log.h"

#include <cerrno>
#include <sched.h>
#include <seccomp.h>
#include <sys/socket.h>

namespace player {

namespace {

// Denied outright with EPERM: debugging other processes, BPF, perf,
// userfaultfd, io_uring, the keyring, mounts and namespaces, kexec,
// kernel modules, exec, fork's own syscalls, and what kernel exploits
// spray or probe with (System V messages, extended attributes, the LDT,
// the kernel log, vmsplice, file handles).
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
    "open_tree_attr",
};

bool deny(scmp_filter_ctx ctx, const char *name)
{
    const int nr = seccomp_syscall_resolve_name(name);
    // A name this libseccomp or kernel does not know cannot be called either.
    return nr == __NR_SCMP_ERROR || seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), nr, 0) == 0;
}

// Threads only: clone without CLONE_THREAD (a fork) fails; clone3 says
// ENOSYS, so glibc falls back to clone, whose flags a filter can read.
// Sockets: AF_UNIX only. personality: only the query (0xffffffff);
// nothing in the player sets one (strace of Play, NVDEC included, and
// Preview).
bool addArgumentRules(scmp_filter_ctx ctx)
{
    return seccomp_rule_add(ctx, SCMP_ACT_ERRNO(EPERM), SCMP_SYS(clone), 1,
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
