//! Hostile archives: path traversal, links leading outside, setuid bits,
//! encryption and garbage all fail or are tamed, leaving nothing behind.

use std::os::unix::ffi::OsStrExt;
use std::os::unix::fs::MetadataExt;

use super::super::ffi;
use super::{Format, Policy, Writer, crafted, mkdir, pack, unpack_to};

#[test]
fn traversal_is_refused() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let x = mkdir(r.join("x/y"));
    let abs = r.join("abs.txt");
    for name in [b"../../evil.txt".as_slice(), b"ok/../../../evil.txt", abs.as_os_str().as_bytes()] {
        crafted(
            &r.join("bad.tar.gz"),
            &[(b"fine.txt", ffi::IFREG, None, b"ok"), (name, ffi::IFREG, None, b"evil")],
        );
        let out = unpack_to(&r.join("bad.tar.gz"), &x, false, Policy::Ask);
        assert_eq!(out.state, "failed");
        assert!(out.error.contains("unsafe path"), "{}", out.error);
        assert!(!r.join("evil.txt").exists() && !r.join("x/evil.txt").exists() && !abs.exists());
        assert_eq!(std::fs::read_dir(&x).unwrap().count(), 0, "staging left behind");
    }
}

#[test]
fn symlinks_are_never_followed() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let outside = mkdir(r.join("outside"));
    let x = mkdir(r.join("x"));
    let target = outside.as_os_str().as_bytes();
    crafted(
        &r.join("bad.tar.gz"),
        &[(b"link", ffi::IFLNK, Some(target), b""), (b"link/pwned.txt", ffi::IFREG, None, b"evil")],
    );
    let out = unpack_to(&r.join("bad.tar.gz"), &x, false, Policy::Ask);
    assert_eq!(out.state, "failed");
    assert!(out.error.contains("through a link"), "{}", out.error);
    assert!(!outside.join("pwned.txt").exists());
    assert_eq!(std::fs::read_dir(&x).unwrap().count(), 0);

    // A link then a file of the same name replaces the link, not its
    // target.
    std::fs::write(outside.join("victim.txt"), "safe").unwrap();
    let victim = outside.join("victim.txt");
    crafted(
        &r.join("swap.tar.gz"),
        &[(b"v", ffi::IFLNK, Some(victim.as_os_str().as_bytes()), b""), (b"v", ffi::IFREG, None, b"evil")],
    );
    let out = unpack_to(&r.join("swap.tar.gz"), &x, false, Policy::Ask);
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(std::fs::read_to_string(&victim).unwrap(), "safe");
    assert_eq!(std::fs::read_to_string(x.join("v")).unwrap(), "evil");
}

#[test]
fn setuid_is_dropped() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let mut writer = Writer::create(&r.join("s.tar.gz"), Format::TarGz).unwrap();
    writer.entry(b"suid", ffi::IFREG, 0o4755, 1, (0, 0), (0, 0), None).unwrap();
    writer.data(b"x").unwrap();
    writer.finish().unwrap();
    let out = unpack_to(&r.join("s.tar.gz"), &mkdir(r.join("x")), false, Policy::Ask);
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(std::fs::metadata(r.join("x/suid")).unwrap().mode() & 0o7777, 0o755);
}

#[test]
fn encrypted_and_garbage_fail_clearly() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    std::fs::write(r.join("secret.txt"), "hidden").unwrap();
    let archive = pack(&[r.join("secret.txt")], r, Some("locked"), Format::ZipCrypt);
    let x = mkdir(r.join("x"));
    let out = unpack_to(&archive, &x, false, Policy::Ask);
    assert_eq!(out.state, "failed");
    assert!(out.error.contains("password-protected"), "{}", out.error);
    assert_eq!(std::fs::read_dir(&x).unwrap().count(), 0);

    std::fs::write(r.join("fake.zip"), "not an archive at all").unwrap();
    let out = unpack_to(&r.join("fake.zip"), &x, false, Policy::Ask);
    assert_eq!(out.state, "failed");
    assert!(out.error.starts_with("Cannot extract “fake.zip”"), "{}", out.error);
}
