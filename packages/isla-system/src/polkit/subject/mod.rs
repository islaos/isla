//! Who asks and who may answer: the requesting process as the kernel
//! reports it (process.rs), whether a desktop entry runs a given program
//! (resolve.rs), and here the users polkitd lets authenticate, the first
//! one to ask for, and their names.

pub mod process;
pub mod resolve;

use std::collections::HashMap;
use std::ffi::CStr;

use serde_json::{Value, json};
use zbus::zvariant::OwnedValue;

/// The uids of the `unix-user` identities, in polkitd's order, once each.
/// polkitd already expands groups into their users.
pub fn users(identities: &[(String, HashMap<String, OwnedValue>)]) -> Vec<u32> {
    let mut out = Vec::new();
    for (kind, fields) in identities {
        let uid = fields.get("uid").and_then(|v| u32::try_from(v).ok());
        if let (true, Some(uid)) = (kind == "unix-user", uid)
            && !out.contains(&uid)
        {
            out.push(uid);
        }
    }
    out
}

/// This process's user.
pub fn own_uid() -> u32 {
    // SAFETY: getuid always succeeds and touches no memory.
    unsafe { libc::getuid() }
}

/// The user to ask for first: this process's own user when it may answer,
/// else polkitd's first.
pub fn first(users: &[u32]) -> Option<u32> {
    let me = own_uid();
    users.contains(&me).then_some(me).or_else(|| users.first().copied())
}

/// A user's login name and full name (GECOS's first field).
pub fn user_name(uid: u32) -> Option<(String, String)> {
    let mut buf = vec![0u8; 16384];
    // SAFETY: passwd is plain data; all-zero is a valid value (null
    // pointers), which getpwuid_r overwrites.
    let mut entry: libc::passwd = unsafe { std::mem::zeroed() };
    let mut found: *mut libc::passwd = std::ptr::null_mut();
    // SAFETY: every pointer is valid for the call, and `buf` outlives the
    // strings getpwuid_r points `entry` into.
    let rc =
        unsafe { libc::getpwuid_r(uid, &raw mut entry, buf.as_mut_ptr().cast(), buf.len(), &raw mut found) };
    if rc != 0 || found.is_null() || entry.pw_name.is_null() {
        return None;
    }
    // SAFETY: non-null fields point into `buf`, NUL terminated.
    let text = |p: *const libc::c_char| unsafe { CStr::from_ptr(p) }.to_string_lossy().into_owned();
    let name = text(entry.pw_name);
    let gecos = if entry.pw_gecos.is_null() { String::new() } else { text(entry.pw_gecos) };
    let full = gecos.split(',').next().unwrap_or_default().trim().to_owned();
    Some((name, full))
}

/// The island's list: {uid, name, fullName, me} for each user with a name.
pub fn describe(users: &[u32]) -> Value {
    let me = own_uid();
    let list: Vec<Value> = users
        .iter()
        .filter_map(|&uid| {
            let (name, full) = user_name(uid)?;
            Some(json!({ "uid": uid, "name": name, "fullName": full, "me": uid == me }))
        })
        .collect();
    Value::Array(list)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keeps_users_once_and_skips_groups() {
        let user =
            |uid: u32| ("unix-user".to_owned(), HashMap::from([("uid".to_owned(), OwnedValue::from(uid))]));
        let group = ("unix-group".to_owned(), HashMap::from([("gid".to_owned(), OwnedValue::from(1u32))]));
        assert_eq!(users(&[user(1000), group, user(0), user(1000)]), vec![1000, 0]);
    }
}
