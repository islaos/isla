// The syscalls the player's seccomp filter denies by name, and what it knows about the names libseccomp may not.
#pragma once

namespace player {

// Denied outright with EPERM: debugging other processes, BPF, perf,
// userfaultfd, io_uring, the keyring, mounts and namespaces, kexec,
// kernel modules, exec, fork's own syscalls, and what kernel exploits
// spray or probe with (System V messages, extended attributes, the LDT,
// the kernel log, vmsplice, file handles), and what a file's owner can
// still change through the read only video fd, which Landlock has no right
// for: its mode, group, times and extended attributes (setxattr above,
// removal here), plus System V shared memory, which no scope caps. The
// inode flag and fs-verity ioctls are in addArgumentRules.
inline constexpr const char *kDenied[] = {
    "ptrace",
    "process_vm_readv",
    "process_vm_writev",
    "bpf",
    "perf_event_open",
    "userfaultfd",
    "io_uring_setup",
    "io_uring_enter",
    "io_uring_register",
    "keyctl",
    "add_key",
    "request_key",
    "mount",
    "umount2",
    "pivot_root",
    "setns",
    "unshare",
    "kexec_load",
    "kexec_file_load",
    "init_module",
    "finit_module",
    "delete_module",
    "execve",
    "execveat",
    "fork",
    "vfork",
    "fsopen",
    "fsconfig",
    "fsmount",
    "move_mount",
    "open_tree",
    "mount_setattr",
    "msgget",
    "msgsnd",
    "msgrcv",
    "msgctl",
    "setxattr",
    "lsetxattr",
    "fsetxattr",
    "setxattrat",
    "modify_ldt",
    "syslog",
    "vmsplice",
    "name_to_handle_at",
    "open_by_handle_at",
    "open_tree_attr",
    "chmod",
    "fchmod",
    "fchmodat",
    "fchmodat2",
    "chown",
    "fchown",
    "lchown",
    "fchownat",
    "chown32",
    "fchown32",
    "lchown32",
    "utime",
    "utimes",
    "futimesat",
    "utimensat",
    "utimensat_time64",
    "removexattr",
    "lremovexattr",
    "fremovexattr",
    "removexattrat",
    "shmget",
    "shmat",
    "shmctl",
    "file_setattr",
    "file_getattr",
};

// Names that only some architectures have (legacy or 32 bit calls, the LDT):
// absent from the native table they cannot be called here, so skipping them
// is right. Any other name no table knows is a bug, and setup fails.
inline constexpr const char *kArchSpecific[] = {
    "chmod",  "chown",     "lchown",           "chown32", "fchown32", "lchown32",   "utime",
    "utimes", "futimesat", "utimensat_time64", "fork",    "vfork",    "modify_ldt",
};

// Syscalls newer than an older libseccomp's table, by their number (the
// same on every architecture): without it a name the library does not
// know would be skipped as "not callable" while the kernel runs it.
struct Numbered
{
    const char *name;
    int nr;
};
inline constexpr Numbered kNewer[] = {
    {"fchmodat2", 452},      {"setxattrat", 463},   {"removexattrat", 466},
    {"open_tree_attr", 467}, {"file_getattr", 468}, {"file_setattr", 469},
};

} // namespace player
