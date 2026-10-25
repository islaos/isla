//! The jail's Landlock ruleset: nothing written but device nodes, nothing run but the tool.
//!
//! The wallpaper player's (its landlock.cpp), plus exec: no writing,
//! truncating, creating or removing anything, but opening device nodes
//! under /dev for writing (/dev/null), so the input fd cannot be reopened
//! writable through /proc/self/fd and nothing else is written; and no
//! exec but of the tool and its ELF interpreter. The interpreter can map
//! another program by itself, so this narrows exec rather than closing it;
//! whatever runs stays in the same jail.

use std::ffi::{CStr, CString};
use std::os::unix::ffi::OsStrExt;
use std::path::Path;

const CREATE_RULESET_VERSION: u32 = 1;
const RULE_PATH_BENEATH: libc::c_int = 1;

const FS_EXECUTE: u64 = 1 << 0;
const FS_WRITE_FILE: u64 = 1 << 1;
const FS_REMOVE_DIR: u64 = 1 << 4;
const FS_REMOVE_FILE: u64 = 1 << 5;
const FS_MAKE_CHAR: u64 = 1 << 6;
const FS_MAKE_DIR: u64 = 1 << 7;
const FS_MAKE_REG: u64 = 1 << 8;
const FS_MAKE_SOCK: u64 = 1 << 9;
const FS_MAKE_FIFO: u64 = 1 << 10;
const FS_MAKE_BLOCK: u64 = 1 << 11;
const FS_MAKE_SYM: u64 = 1 << 12;
const FS_REFER: u64 = 1 << 13;
const FS_TRUNCATE: u64 = 1 << 14;
const SCOPE_ABSTRACT_UNIX_SOCKET: u64 = 1 << 0;
const SCOPE_SIGNAL: u64 = 1 << 1;

/// `struct landlock_ruleset_attr` as of ABI 6.
#[repr(C)]
struct RulesetAttr {
    handled_access_fs: u64,
    handled_access_net: u64,
    scoped: u64,
}

/// `struct landlock_path_beneath_attr`, packed in the uapi header.
#[repr(C, packed)]
struct PathBeneath {
    allowed_access: u64,
    parent_fd: i32,
}

/// Applies the ruleset to this thread and what it execs, no_new_privs
/// included: writes only to device nodes, and exec only of the files in
/// `exec` (the tool and its ELF interpreter). Fails closed: a kernel
/// without Landlock or with an ABI below 3 (no truncate right, so
/// `open("/proc/self/fd/3", O_RDONLY | O_TRUNC)` would still empty the
/// file) is an error, and the tool never runs.
pub(super) fn restrict(exec: &[&Path]) -> Result<(), String> {
    // SAFETY: the version query takes no attr.
    let abi =
        unsafe { libc::syscall(libc::SYS_landlock_create_ruleset, 0usize, 0usize, CREATE_RULESET_VERSION) };
    if abi < 3 {
        let why = if abi < 0 { std::io::Error::last_os_error().to_string() } else { format!("ABI {abi}") };
        return Err(format!("Landlock ABI 3 (Linux 6.2) is needed: {why}"));
    }
    let handled = FS_EXECUTE
        | FS_WRITE_FILE
        | FS_REMOVE_DIR
        | FS_REMOVE_FILE
        | FS_MAKE_CHAR
        | FS_MAKE_DIR
        | FS_MAKE_REG
        | FS_MAKE_SOCK
        | FS_MAKE_FIFO
        | FS_MAKE_BLOCK
        | FS_MAKE_SYM
        | FS_REFER
        | FS_TRUNCATE;
    // ABI 6: no connecting to abstract sockets or signalling outside.
    let (scoped, size) =
        if abi >= 6 { (SCOPE_ABSTRACT_UNIX_SOCKET | SCOPE_SIGNAL, 24usize) } else { (0, 16) };
    let attr = RulesetAttr { handled_access_fs: handled, handled_access_net: 0, scoped };
    // SAFETY: attr outlives the call; size covers only the fields this ABI knows.
    let ruleset = unsafe { libc::syscall(libc::SYS_landlock_create_ruleset, &attr, size, 0u32) } as i32;
    if ruleset < 0 {
        return Err(format!("Landlock ruleset: {}", std::io::Error::last_os_error()));
    }
    let ok = allow(ruleset, c"/dev", FS_WRITE_FILE | FS_TRUNCATE)
        && exec.iter().all(|path| {
            CString::new(path.as_os_str().as_bytes()).is_ok_and(|path| allow(ruleset, &path, FS_EXECUTE))
        })
        // SAFETY: plain syscalls on our ruleset fd.
        && unsafe { libc::prctl(libc::PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) } == 0
        && unsafe { libc::syscall(libc::SYS_landlock_restrict_self, ruleset, 0u32) } == 0;
    let error = std::io::Error::last_os_error();
    // SAFETY: closing the fd we created.
    unsafe { libc::close(ruleset) };
    if ok { Ok(()) } else { Err(format!("Landlock ruleset not applied: {error}")) }
}

/// Allows `access` beneath `path`.
fn allow(ruleset: i32, path: &CStr, access: u64) -> bool {
    // SAFETY: a NUL-terminated path.
    let fd = unsafe { libc::open(path.as_ptr(), libc::O_PATH | libc::O_CLOEXEC) };
    if fd < 0 {
        return false;
    }
    let rule = PathBeneath { allowed_access: access, parent_fd: fd };
    // SAFETY: rule outlives the call.
    let ok =
        unsafe { libc::syscall(libc::SYS_landlock_add_rule, ruleset, RULE_PATH_BENEATH, &rule, 0u32) } == 0;
    // SAFETY: closing the fd we opened.
    unsafe { libc::close(fd) };
    ok
}
