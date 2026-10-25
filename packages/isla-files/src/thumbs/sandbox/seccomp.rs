//! The jail's seccomp filter: the player's denylist plus shared memory and file metadata.
//!
//! The wallpaper player's denylist (its seccomp.cpp); `execveat` passes
//! only with the jail's tool fd and `AT_EMPTY_PATH`, which keeps the jail's
//! own exec working but does not pin the program (an absolute path ignores
//! the fd): Landlock's exec rule does that. Beyond the player: System V
//! shared memory (outside every memory cap but the scope's) and the file's
//! metadata (mode, owner, times, xattrs, flags, fs-verity) out of reach.

use std::io;

/// Denied with `EPERM`, as in the player: debugging, BPF, perf,
/// userfaultfd, io_uring, the keyring, mounts and namespaces, kexec,
/// modules, exec, fork, and what kernel exploits spray or probe with.
/// Beyond the player: System V shared memory, and changing a file's mode,
/// owner, times or xattrs, which an fd opened read only still allows its
/// owner.
#[cfg(target_arch = "x86_64")]
const DENIED: &[libc::c_long] = &[
    libc::SYS_ptrace,
    libc::SYS_process_vm_readv,
    libc::SYS_process_vm_writev,
    libc::SYS_bpf,
    libc::SYS_perf_event_open,
    libc::SYS_userfaultfd,
    libc::SYS_io_uring_setup,
    libc::SYS_io_uring_enter,
    libc::SYS_io_uring_register,
    libc::SYS_keyctl,
    libc::SYS_add_key,
    libc::SYS_request_key,
    libc::SYS_mount,
    libc::SYS_umount2,
    libc::SYS_pivot_root,
    libc::SYS_setns,
    libc::SYS_unshare,
    libc::SYS_kexec_load,
    libc::SYS_kexec_file_load,
    libc::SYS_init_module,
    libc::SYS_finit_module,
    libc::SYS_delete_module,
    libc::SYS_execve,
    libc::SYS_fork,
    libc::SYS_vfork,
    libc::SYS_fsopen,
    libc::SYS_fsconfig,
    libc::SYS_fsmount,
    libc::SYS_move_mount,
    libc::SYS_open_tree,
    libc::SYS_mount_setattr,
    467, // open_tree_attr
    libc::SYS_msgget,
    libc::SYS_msgsnd,
    libc::SYS_msgrcv,
    libc::SYS_msgctl,
    libc::SYS_shmget,
    libc::SYS_shmat,
    libc::SYS_shmctl,
    libc::SYS_setxattr,
    libc::SYS_lsetxattr,
    libc::SYS_fsetxattr,
    463, // setxattrat
    libc::SYS_removexattr,
    libc::SYS_lremovexattr,
    libc::SYS_fremovexattr,
    466, // removexattrat
    libc::SYS_modify_ldt,
    libc::SYS_syslog,
    libc::SYS_vmsplice,
    libc::SYS_name_to_handle_at,
    libc::SYS_open_by_handle_at,
    libc::SYS_chmod,
    libc::SYS_fchmod,
    libc::SYS_fchmodat,
    libc::SYS_fchmodat2,
    libc::SYS_chown,
    libc::SYS_fchown,
    libc::SYS_lchown,
    libc::SYS_fchownat,
    libc::SYS_utime,
    libc::SYS_utimes,
    libc::SYS_futimesat,
    libc::SYS_utimensat,
];

/// ioctls that set inode flags (chattr) and fsxattrs, or seal the file
/// read only for good (fs-verity, which wants a read only fd), refused
/// with EPERM.
const FS_IOC_SETFLAGS: u32 = 0x4008_6602;
const FS_IOC32_SETFLAGS: u32 = 0x4004_6602;
const FS_IOC_FSSETXATTR: u32 = 0x401c_5820;
const FS_IOC_ENABLE_VERITY: u32 = 0x4080_6685;

const AUDIT_ARCH_X86_64: u32 = 0xc000_003e;
const X32_SYSCALL_BIT: u32 = 0x4000_0000;
const RET_ALLOW: u32 = 0x7fff_0000;
const RET_KILL_PROCESS: u32 = 0x8000_0000;
const RET_ERRNO: u32 = 0x0005_0000;

const LD_ABS: u16 = 0x20; // BPF_LD | BPF_W | BPF_ABS
const JEQ: u16 = 0x15; // BPF_JMP | BPF_JEQ | BPF_K
const JGE: u16 = 0x35; // BPF_JMP | BPF_JGE | BPF_K
const JSET: u16 = 0x45; // BPF_JMP | BPF_JSET | BPF_K
const RET: u16 = 0x06; // BPF_RET | BPF_K

#[repr(C)]
struct SockFilter {
    code: u16,
    jt: u8,
    jf: u8,
    k: u32,
}

#[repr(C)]
struct SockFprog {
    len: u16,
    filter: *const SockFilter,
}

/// A condition on a syscall argument's low 32 bits (the kernel reads the
/// ones used here as `int`).
enum Cond {
    Eq(usize, u32),
    HasBits(usize, u32),
}

#[derive(Default)]
struct Filter(Vec<SockFilter>);

impl Filter {
    fn op(&mut self, code: u16, k: u32, jt: u8, jf: u8) {
        self.0.push(SockFilter { code, jt, jf, k });
    }

    fn load_nr(&mut self) {
        self.op(LD_ABS, 0, 0, 0);
    }

    /// `seccomp_data.args[n]`, its low word (little endian).
    fn load_arg(&mut self, n: usize) {
        self.op(LD_ABS, 16 + 8 * n as u32, 0, 0);
    }

    fn deny(&mut self, nr: libc::c_long, errno: i32) {
        self.load_nr();
        self.op(JEQ, nr as u32, 0, 1);
        self.op(RET, RET_ERRNO | errno as u32, 0, 0);
    }

    /// `nr` runs only when every condition holds, else fails with `errno`.
    fn allow_only(&mut self, nr: libc::c_long, conds: &[Cond], errno: i32) {
        let n = conds.len() as u8;
        self.load_nr();
        self.op(JEQ, nr as u32, 0, 2 * n + 2);
        for (i, cond) in conds.iter().enumerate() {
            let skip = 2 * (n - 1 - i as u8) + 1;
            match *cond {
                Cond::Eq(arg, value) => {
                    self.load_arg(arg);
                    self.op(JEQ, value, 0, skip);
                }
                Cond::HasBits(arg, bits) => {
                    self.load_arg(arg);
                    self.op(JSET, bits, 0, skip);
                }
            }
        }
        self.op(RET, RET_ALLOW, 0, 0);
        self.op(RET, RET_ERRNO | errno as u32, 0, 0);
    }

    /// `nr` fails with `errno` when argument `arg` is one of `values`.
    fn deny_values(&mut self, nr: libc::c_long, arg: usize, values: &[u32], errno: i32) {
        let m = values.len() as u8;
        self.load_nr();
        self.op(JEQ, nr as u32, 0, m + 3);
        self.load_arg(arg);
        for (j, &value) in values.iter().enumerate() {
            self.op(JEQ, value, m - j as u8, 0);
        }
        self.op(RET, RET_ALLOW, 0, 0);
        self.op(RET, RET_ERRNO | errno as u32, 0, 0);
    }
}

/// The program: another architecture or the x32 ABI kills the process;
/// `execveat` only with `tool_fd` and `AT_EMPTY_PATH`, `execve` never; threads but
/// no fork (`clone` needs `CLONE_THREAD`; `clone3` says ENOSYS so glibc
/// falls back to `clone`); `AF_UNIX` sockets only; `personality` only
/// queried; the denylist; everything else allowed.
#[cfg(target_arch = "x86_64")]
fn program(tool_fd: i32) -> Vec<SockFilter> {
    let mut f = Filter::default();
    f.op(LD_ABS, 4, 0, 0);
    f.op(JEQ, AUDIT_ARCH_X86_64, 1, 0);
    f.op(RET, RET_KILL_PROCESS, 0, 0);
    f.load_nr();
    f.op(JGE, X32_SYSCALL_BIT, 0, 1);
    f.op(RET, RET_KILL_PROCESS, 0, 0);
    let pinned = [Cond::Eq(0, tool_fd as u32), Cond::Eq(4, libc::AT_EMPTY_PATH as u32)];
    f.allow_only(libc::SYS_execveat, &pinned, libc::EPERM);
    f.allow_only(libc::SYS_clone, &[Cond::HasBits(0, libc::CLONE_THREAD as u32)], libc::EPERM);
    f.deny(libc::SYS_clone3, libc::ENOSYS);
    for nr in [libc::SYS_socket, libc::SYS_socketpair] {
        f.allow_only(nr, &[Cond::Eq(0, libc::AF_UNIX as u32)], libc::EAFNOSUPPORT);
    }
    f.allow_only(libc::SYS_personality, &[Cond::Eq(0, 0xffff_ffff)], libc::EPERM);
    let setflags = [FS_IOC_SETFLAGS, FS_IOC32_SETFLAGS, FS_IOC_FSSETXATTR, FS_IOC_ENABLE_VERITY];
    f.deny_values(libc::SYS_ioctl, 1, &setflags, libc::EPERM);
    for &nr in DENIED {
        f.deny(nr, libc::EPERM);
    }
    f.op(RET, RET_ALLOW, 0, 0);
    f.0
}

/// Installs the filter on this thread (no_new_privs is already set by
/// Landlock); an error when the kernel refused it.
#[cfg(target_arch = "x86_64")]
pub(super) fn install(tool_fd: i32) -> Result<(), String> {
    let filter = program(tool_fd);
    let prog = SockFprog { len: filter.len() as u16, filter: filter.as_ptr() };
    // SAFETY: prog points at `filter`, alive for the call.
    let ok = unsafe { libc::prctl(libc::PR_SET_SECCOMP, libc::SECCOMP_MODE_FILTER, &prog) } == 0;
    if ok { Ok(()) } else { Err(format!("seccomp filter not installed: {}", io::Error::last_os_error())) }
}

/// Only x86_64's syscall numbers are written down: elsewhere the jail
/// refuses to run anything.
#[cfg(not(target_arch = "x86_64"))]
pub(super) fn install(_tool_fd: i32) -> Result<(), String> {
    Err("the thumbnail sandbox supports x86_64 only".into())
}
