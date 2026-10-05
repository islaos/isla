//! Archives as jobs: `extract` unpacks whatever libarchive reads (zip, tar
//! with any filter, 7z, rar, iso, single compressed files) through a hidden
//! staging folder, `compress` writes zip or tar.gz. PROTOCOL.md, "Archives".
//! This root holds the helpers shared by the reader and the writer.

use std::ffi::{CStr, CString};

use anyhow::{Result, anyhow};

mod compress;
mod extract;
mod ffi;
mod format;
mod paths;
mod reader;
#[cfg(test)]
mod tests;
mod unpack;
mod writer;

pub use compress::compress;
pub use extract::extract;
pub use format::Format;

const BUF: usize = 1 << 20;

fn cstring(bytes: &[u8]) -> Result<CString> {
    CString::new(bytes).map_err(|_| anyhow!("a name holds a NUL byte"))
}

fn owned(text: *const libc::c_char) -> Option<Vec<u8>> {
    // SAFETY: libarchive returns NULL or a NUL-terminated string that
    // stays valid until the entry changes; it is copied right away.
    (!text.is_null()).then(|| unsafe { CStr::from_ptr(text) }.to_bytes().to_vec())
}

/// libarchive converts entry names through the thread's locale, and the
/// core never calls setlocale (C, ASCII); this thread reads and writes them
/// as UTF-8 until dropped.
struct Utf8Locale {
    old: libc::locale_t,
    new: libc::locale_t,
}

impl Utf8Locale {
    fn enter() -> Option<Utf8Locale> {
        // SAFETY: newlocale gets a valid name and no base; uselocale gets
        // the locale it just made, which lives until drop.
        unsafe {
            let new = libc::newlocale(libc::LC_CTYPE_MASK, c"C.UTF-8".as_ptr(), std::ptr::null_mut());
            if new.is_null() {
                return None;
            }
            let old = libc::uselocale(new);
            Some(Utf8Locale { old, new })
        }
    }
}

impl Drop for Utf8Locale {
    fn drop(&mut self) {
        // SAFETY: `old` was this thread's locale; `new` is in use by no one
        // once it is switched back.
        unsafe {
            libc::uselocale(self.old);
            libc::freelocale(self.new);
        }
    }
}
