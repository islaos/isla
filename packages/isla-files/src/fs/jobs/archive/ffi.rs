//! The few libarchive calls the core makes (libarchive.so, found through
//! pkg-config by build.rs).
#![allow(non_camel_case_types)]

use libc::{c_char, c_int, c_long, c_uint, c_void, mode_t, size_t, ssize_t, time_t};

pub enum archive {}
pub enum archive_entry {}

pub const OK: c_int = 0;
pub const EOF: c_int = 1;
pub const RETRY: c_int = -10;
pub const WARN: c_int = -20;
pub const FORMAT_BASE_MASK: c_int = 0xff0000;
pub const FORMAT_RAW: c_int = 0x90000;
pub const IFMT: mode_t = 0o170000;
pub const IFREG: mode_t = 0o100000;
pub const IFLNK: mode_t = 0o120000;
pub const IFDIR: mode_t = 0o040000;

unsafe extern "C" {
    pub fn archive_read_new() -> *mut archive;
    pub fn archive_read_support_filter_all(a: *mut archive) -> c_int;
    pub fn archive_read_support_format_all(a: *mut archive) -> c_int;
    pub fn archive_read_support_format_raw(a: *mut archive) -> c_int;
    pub fn archive_read_open_filename(a: *mut archive, path: *const c_char, block: size_t) -> c_int;
    pub fn archive_read_next_header(a: *mut archive, entry: *mut *mut archive_entry) -> c_int;
    pub fn archive_read_data(a: *mut archive, buf: *mut c_void, size: size_t) -> ssize_t;
    pub fn archive_read_has_encrypted_entries(a: *mut archive) -> c_int;
    pub fn archive_read_free(a: *mut archive) -> c_int;
    pub fn archive_filter_bytes(a: *mut archive, n: c_int) -> i64;
    pub fn archive_format(a: *mut archive) -> c_int;
    pub fn archive_error_string(a: *mut archive) -> *const c_char;

    pub fn archive_write_new() -> *mut archive;
    pub fn archive_write_set_format_zip(a: *mut archive) -> c_int;
    pub fn archive_write_set_format_pax_restricted(a: *mut archive) -> c_int;
    pub fn archive_write_add_filter_gzip(a: *mut archive) -> c_int;
    pub fn archive_write_open_filename(a: *mut archive, path: *const c_char) -> c_int;
    pub fn archive_write_header(a: *mut archive, entry: *mut archive_entry) -> c_int;
    pub fn archive_write_data(a: *mut archive, buf: *const c_void, size: size_t) -> ssize_t;
    pub fn archive_write_close(a: *mut archive) -> c_int;
    pub fn archive_write_free(a: *mut archive) -> c_int;

    pub fn archive_entry_new() -> *mut archive_entry;
    pub fn archive_entry_clear(e: *mut archive_entry) -> *mut archive_entry;
    pub fn archive_entry_free(e: *mut archive_entry);
    pub fn archive_entry_pathname(e: *mut archive_entry) -> *const c_char;
    pub fn archive_entry_symlink(e: *mut archive_entry) -> *const c_char;
    pub fn archive_entry_hardlink(e: *mut archive_entry) -> *const c_char;
    pub fn archive_entry_filetype(e: *mut archive_entry) -> mode_t;
    pub fn archive_entry_perm(e: *mut archive_entry) -> mode_t;
    pub fn archive_entry_mtime(e: *mut archive_entry) -> time_t;
    pub fn archive_entry_mtime_nsec(e: *mut archive_entry) -> c_long;
    pub fn archive_entry_mtime_is_set(e: *mut archive_entry) -> c_int;
    pub fn archive_entry_is_encrypted(e: *mut archive_entry) -> c_int;
    pub fn archive_entry_copy_pathname(e: *mut archive_entry, path: *const c_char);
    pub fn archive_entry_copy_symlink(e: *mut archive_entry, target: *const c_char);
    pub fn archive_entry_set_filetype(e: *mut archive_entry, kind: c_uint);
    pub fn archive_entry_set_perm(e: *mut archive_entry, perm: mode_t);
    pub fn archive_entry_set_size(e: *mut archive_entry, size: i64);
    pub fn archive_entry_set_mtime(e: *mut archive_entry, secs: time_t, nsec: c_long);
    pub fn archive_entry_set_uid(e: *mut archive_entry, uid: i64);
    pub fn archive_entry_set_gid(e: *mut archive_entry, gid: i64);
}

// Writers only the tests need, for fixtures of the formats the island
// reads but does not write.
#[cfg(test)]
unsafe extern "C" {
    pub fn archive_write_add_filter_xz(a: *mut archive) -> c_int;
    pub fn archive_write_add_filter_zstd(a: *mut archive) -> c_int;
    pub fn archive_write_add_filter_bzip2(a: *mut archive) -> c_int;
    pub fn archive_write_set_format_7zip(a: *mut archive) -> c_int;
    pub fn archive_write_set_format_raw(a: *mut archive) -> c_int;
    pub fn archive_write_set_options(a: *mut archive, options: *const c_char) -> c_int;
    pub fn archive_write_set_passphrase(a: *mut archive, passphrase: *const c_char) -> c_int;
}
