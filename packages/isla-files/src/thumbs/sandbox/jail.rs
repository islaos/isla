//! The jail, `isla-files jail TOOL ARGS...`: confines itself, then becomes the tool.
//!
//! The first program inside bubblewrap: applies Landlock, the resource
//! limits and the seccomp filter, says so on the status fd, then execs the
//! tool through the fd the filter pins.

use std::ffi::{CString, OsString};
use std::os::unix::ffi::OsStrExt;
use std::path::Path;

use super::{INPUT_FD, OUTPUT_FD, STATUS_FD, TOOL_FD, elf, landlock, seccomp};

/// The jail could not be applied: the tool never runs.
const JAIL_FAILED: i32 = 125;
/// The exec of the tool failed.
const EXEC_FAILED: i32 = 126;

/// Seconds of processor time, all threads together: twice the file's 15 s
/// budget, the most the scope's 200% quota allows in it.
const CPU_SECONDS: u64 = 30;
/// Heap and other private writable memory, as the player's scope (1 GiB).
const DATA_BYTES: u64 = 1 << 30;
/// All mappings, shared ones included (`RLIMIT_DATA` counts only private
/// writable ones): ffmpeg peaks at 1.6 GiB on an 8K HEVC frame.
const ADDRESS_BYTES: u64 = 3 << 30;
/// Threads (tasks), counted in bubblewrap's user namespace, as the scope's
/// `TasksMax`; ffmpeg runs about ten.
const TASKS: u64 = 64;

/// Never returns: becomes the tool, or exits with why it could not.
pub fn main(args: &[OsString]) -> ! {
    let error = match enter(args) {
        Ok(never) => match never {},
        Err(error) => error,
    };
    eprintln!("isla-files jail: {}", error.1);
    std::process::exit(error.0)
}

fn enter(args: &[OsString]) -> Result<std::convert::Infallible, (i32, String)> {
    let fail = |why: String| (JAIL_FAILED, why);
    let (tool, _) = args.split_first().ok_or_else(|| fail("no tool given".into()))?;
    let argv = args.iter().map(|a| CString::new(a.as_bytes())).collect::<Result<Vec<_>, _>>();
    let argv = argv.map_err(|_| fail("an argument holds a NUL".into()))?;
    take_fds().map_err(fail)?;
    let path = CString::new(tool.as_bytes()).map_err(|_| fail("the tool's path holds a NUL".into()))?;
    // SAFETY: a NUL-terminated path; dup3 onto a fixed number, the one the
    // filter pins.
    let opened = unsafe { libc::open(path.as_ptr(), libc::O_PATH | libc::O_CLOEXEC) };
    if opened < 0 || unsafe { libc::dup3(opened, TOOL_FD, libc::O_CLOEXEC) } != TOOL_FD {
        return Err(fail(format!("cannot open the tool: {}", std::io::Error::last_os_error())));
    }
    // SAFETY: closing the fd we opened.
    unsafe { libc::close(opened) };
    // Exec is allowed on the tool and the ELF interpreter the kernel loads
    // it with, nothing else.
    let tool = Path::new(tool);
    let interpreter = elf::interpreter(tool);
    let exec: Vec<&Path> = std::iter::once(tool).chain(interpreter.as_deref()).collect();
    landlock::restrict(&exec).map_err(fail)?;
    own_user_namespace().map_err(fail)?;
    limit().map_err(fail)?;
    seccomp::install(TOOL_FD).map_err(fail)?;
    // SAFETY: writes one byte from a static buffer.
    if unsafe { libc::write(STATUS_FD, b"J".as_ptr().cast(), 1) } != 1 {
        return Err(fail("cannot report the jail".into()));
    }
    let mut ptrs: Vec<*mut libc::c_char> = argv.iter().map(|a| a.as_ptr().cast_mut()).collect();
    ptrs.push(std::ptr::null_mut());
    let env: [*mut libc::c_char; 1] = [std::ptr::null_mut()];
    // SAFETY: NUL-terminated strings in null-terminated arrays that outlive the call.
    unsafe {
        libc::execveat(TOOL_FD, c"".as_ptr(), ptrs.as_ptr(), env.as_ptr(), libc::AT_EMPTY_PATH);
    }
    let error = std::io::Error::last_os_error();
    // SAFETY: as above.
    unsafe { libc::write(STATUS_FD, b"E".as_ptr().cast(), 1) };
    Err((EXEC_FAILED, format!("cannot exec {}: {error}", tool.to_string_lossy())))
}

/// The fds bubblewrap passed: the status fd closes on exec, the input must
/// be there, and the output pipe becomes stdout (whatever ran before the
/// jail wrote to bubblewrap's, /dev/null).
fn take_fds() -> Result<(), String> {
    // SAFETY: fcntl, dup2 and close on fixed fd numbers, checked first.
    let ok = unsafe {
        libc::fcntl(STATUS_FD, libc::F_SETFD, libc::FD_CLOEXEC) == 0
            && libc::fcntl(INPUT_FD, libc::F_GETFD) >= 0
            && libc::dup2(OUTPUT_FD, libc::STDOUT_FILENO) == libc::STDOUT_FILENO
            && libc::close(OUTPUT_FD) == 0
    };
    if ok { Ok(()) } else { Err("the status, input or output fd is missing".into()) }
}

/// Processor time, memory and task caps, no real-time priority, no files
/// written at all (Landlock already refuses every path but device nodes)
/// and no core dumps. Inside the systemd scope its own caps come on top.
fn limit() -> Result<(), String> {
    let limits = [
        (libc::RLIMIT_CPU, CPU_SECONDS),
        (libc::RLIMIT_DATA, DATA_BYTES),
        (libc::RLIMIT_AS, ADDRESS_BYTES),
        (libc::RLIMIT_NPROC, TASKS),
        (libc::RLIMIT_RTPRIO, 0),
        (libc::RLIMIT_FSIZE, 0),
        (libc::RLIMIT_CORE, 0),
    ];
    for (resource, value) in limits {
        let limit = libc::rlimit { rlim_cur: value, rlim_max: value };
        // SAFETY: a valid rlimit struct.
        if unsafe { libc::setrlimit(resource, &limit) } != 0 {
            return Err(format!("setrlimit: {}", std::io::Error::last_os_error()));
        }
    }
    Ok(())
}

/// Whether this runs in a user namespace of its own, which `RLIMIT_NPROC`
/// needs to count only the sandbox's tasks: a setuid bubblewrap without
/// user namespaces leaves the host's identity map, where that limit would
/// count every task of the user. Then the jail refuses (a `Skip`).
fn own_user_namespace() -> Result<(), String> {
    let map = std::fs::read_to_string("/proc/self/uid_map").map_err(|e| format!("uid_map: {e}"))?;
    let fields: Vec<&str> = map.split_whitespace().collect();
    if fields == ["0", "0", "4294967295"] {
        return Err("no user namespace of its own (a setuid bubblewrap?)".into());
    }
    Ok(())
}
