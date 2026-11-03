//! Text for Quick Look (`readText`), of local files and Drive files.

use std::io::Read;
use std::path::Path;

use anyhow::{Context, Result, bail};
use serde_json::{Value, json};

use crate::proto::{Handled, Req};

/// Bytes `readText` returns when the request does not say.
const DEFAULT_MAX: u64 = 64 * 1024;

/// A NUL byte this far into the file marks it binary, like git and grep.
const SNIFF: usize = 8 * 1024;

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "readText" => req.spawn(|req| {
            let path = req.str("path")?;
            let max = req.u64("max", DEFAULT_MAX);
            if crate::drive::is_drive(&path) {
                return crate::drive::read_text(&path, max);
            }
            read_text(Path::new(&path), max)
        }),
        _ => return Err(req),
    }
    Ok(())
}

/// `{"text", "truncated", "binary"}` for the first `max` bytes of `path`.
/// The cut lands on a character boundary so no character is mangled;
/// anything that is not UTF-8 counts as binary and comes back empty.
pub fn read_text(path: &Path, max: u64) -> Result<Value> {
    let file = std::fs::File::open(path).with_context(|| format!("cannot open {}", path.display()))?;
    if file.metadata()?.is_dir() {
        bail!("{} is a directory", path.display());
    }
    // One byte past `max` tells whether there is more, also for files whose
    // reported size is wrong (/proc, pipes).
    let mut buf = Vec::new();
    file.take(max.saturating_add(1)).read_to_end(&mut buf)?;
    Ok(text_reply(buf, max))
}

/// The `readText` reply for a file's first bytes, read up to `max` + 1 so
/// the extra byte tells whether there is more.
pub fn text_reply(mut buf: Vec<u8>, max: u64) -> Value {
    let truncated = buf.len() as u64 > max;
    buf.truncate(max as usize);
    if buf[..buf.len().min(SNIFF)].contains(&0) {
        return json!({ "text": "", "truncated": truncated, "binary": true });
    }
    let text = match String::from_utf8(buf) {
        Ok(text) => text,
        // `error_len() == None`: the bytes end inside a character, which is
        // where the cut fell. Keep everything before it.
        Err(error) if error.utf8_error().error_len().is_none() => {
            let valid = error.utf8_error().valid_up_to();
            let mut bytes = error.into_bytes();
            bytes.truncate(valid);
            String::from_utf8(bytes).expect("prefix up to valid_up_to is UTF-8")
        }
        Err(_) => return json!({ "text": "", "truncated": truncated, "binary": true }),
    };
    json!({ "text": text, "truncated": truncated, "binary": false })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn read(bytes: &[u8], max: u64) -> Value {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("f");
        std::fs::write(&path, bytes).unwrap();
        read_text(&path, max).unwrap()
    }

    #[test]
    fn whole_file() {
        let v = read(b"hello\nworld\n", 100);
        assert_eq!(v["text"], "hello\nworld\n");
        assert_eq!(v["truncated"], false);
        assert_eq!(v["binary"], false);
    }

    #[test]
    fn truncation() {
        let v = read(b"0123456789", 4);
        assert_eq!(v["text"], "0123");
        assert_eq!(v["truncated"], true);
        // Exactly `max` bytes is not truncated.
        let v = read(b"0123", 4);
        assert_eq!(v["truncated"], false);
    }

    #[test]
    fn cut_on_char_boundary() {
        // "aç€" is a(1) ç(2) €(3) bytes; cutting at 4 splits the euro sign.
        let v = read("aç€".as_bytes(), 4);
        assert_eq!(v["text"], "aç");
        assert_eq!(v["truncated"], true);
        assert_eq!(v["binary"], false);
    }

    #[test]
    fn binary() {
        let v = read(b"PK\x03\x04\x00\x00data", 100);
        assert_eq!(v["binary"], true);
        assert_eq!(v["text"], "");
        // Latin-1 is not UTF-8.
        let v = read(b"caf\xe9 au lait", 100);
        assert_eq!(v["binary"], true);
        // A broken character at the very end of a whole file is still text
        // up to it (the file was cut by whoever wrote it).
        let v = read(b"ok \xe2\x82", 100);
        assert_eq!(v["text"], "ok ");
        assert_eq!(v["binary"], false);
    }

    #[test]
    fn directory_is_an_error() {
        let dir = tempfile::tempdir().unwrap();
        assert!(read_text(dir.path(), 10).is_err());
    }
}
