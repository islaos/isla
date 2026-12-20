// Permission bits, owner names and birth time.

use super::*;

/// Per class (user, group, other): its read, write and execute bits, the
/// special bit shown in the execute column, and that bit's letter.
pub(super) const MODE_CLASSES: [(u32, u32, u32, u32, char); 3] = [
    (0o400, 0o200, 0o100, 0o4000, 's'),
    (0o040, 0o020, 0o010, 0o2000, 's'),
    (0o004, 0o002, 0o001, 0o1000, 't'),
];

/// `ls -l` style permission bits.
pub fn mode_string(mode: u32) -> String {
    let set = |bit: u32| mode & bit != 0;
    let mut out = String::with_capacity(9);
    for (read, write, exec, special, letter) in MODE_CLASSES {
        out.push(if set(read) { 'r' } else { '-' });
        out.push(if set(write) { 'w' } else { '-' });
        out.push(match (set(exec), set(special)) {
            (true, true) => letter,
            (false, true) => letter.to_ascii_uppercase(),
            (true, false) => 'x',
            (false, false) => '-',
        });
    }
    out
}

pub(super) fn user_name(uid: u32) -> String {
    let mut buf = vec![0 as libc::c_char; 4096];
    let mut pwd: libc::passwd = unsafe { std::mem::zeroed() };
    let mut out: *mut libc::passwd = std::ptr::null_mut();
    // SAFETY: all pointers are live for the call; buf holds the strings.
    let rc = unsafe { libc::getpwuid_r(uid, &mut pwd, buf.as_mut_ptr(), buf.len(), &mut out) };
    if rc != 0 || out.is_null() {
        return uid.to_string();
    }
    // SAFETY: on success pw_name points into buf, NUL terminated.
    unsafe { std::ffi::CStr::from_ptr(pwd.pw_name) }.to_string_lossy().into_owned()
}

pub(super) fn group_name(gid: u32) -> String {
    let mut buf = vec![0 as libc::c_char; 4096];
    let mut grp: libc::group = unsafe { std::mem::zeroed() };
    let mut out: *mut libc::group = std::ptr::null_mut();
    // SAFETY: all pointers are live for the call; buf holds the strings.
    let rc = unsafe { libc::getgrgid_r(gid, &mut grp, buf.as_mut_ptr(), buf.len(), &mut out) };
    if rc != 0 || out.is_null() {
        return gid.to_string();
    }
    // SAFETY: on success gr_name points into buf, NUL terminated.
    unsafe { std::ffi::CStr::from_ptr(grp.gr_name) }.to_string_lossy().into_owned()
}

/// Birth time from statx, 0 when the file system does not keep it.
pub(super) fn birth_time(path: &Path) -> i64 {
    let Ok(c) = CString::new(path.as_os_str().as_bytes()) else { return 0 };
    let mut stx: libc::statx = unsafe { std::mem::zeroed() };
    // SAFETY: valid C string and a writable statx buffer.
    let rc = unsafe { libc::statx(libc::AT_FDCWD, c.as_ptr(), 0, libc::STATX_BTIME, &mut stx) };
    if rc == 0 && stx.stx_mask & libc::STATX_BTIME != 0 { stx.stx_btime.tv_sec } else { 0 }
}
