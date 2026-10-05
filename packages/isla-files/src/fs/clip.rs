//! The Wayland clipboard through `wl-copy`: file lists as
//! `text/uri-list`, plain text as is. Never blocks the caller.

use std::io::Write;
use std::os::unix::process::CommandExt;
use std::path::PathBuf;
use std::process::{Command, Stdio};

use anyhow::{Result, anyhow};

/// `text/uri-list` body: one `file://` URI per line, CRLF separated.
pub fn uri_list(paths: &[PathBuf]) -> String {
    paths.iter().map(|p| format!("{}\r\n", crate::thumbs::uri_for(p))).collect()
}

/// Hands `data` to `wl-copy` (which forks and keeps serving the
/// clipboard); a thread feeds it and reaps the parent.
fn wl_copy(args: &[&str], data: String) -> Result<()> {
    let mut cmd = Command::new("wl-copy");
    cmd.args(args).stdin(Stdio::piped()).stdout(Stdio::null()).stderr(Stdio::null());
    // SAFETY: setsid is async-signal-safe; the server must not die with us.
    unsafe {
        cmd.pre_exec(|| {
            libc::setsid();
            Ok(())
        });
    }
    let mut child = cmd.spawn().map_err(|e| anyhow!("wl-copy: {}", super::sys::io_msg(&e)))?;
    let mut stdin = child.stdin.take().ok_or_else(|| anyhow!("wl-copy has no stdin"))?;
    std::thread::spawn(move || {
        let _ = stdin.write_all(data.as_bytes());
        drop(stdin);
        let _ = child.wait();
    });
    Ok(())
}

pub fn copy_paths(paths: &[PathBuf]) -> Result<()> {
    wl_copy(&["--type", "text/uri-list"], uri_list(paths))
}

pub fn copy_text(text: String) -> Result<()> {
    wl_copy(&[], text)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn uri_lines() {
        let paths = [PathBuf::from("/tmp/a b.png"), PathBuf::from("/tmp/c")];
        assert_eq!(uri_list(&paths), "file:///tmp/a%20b.png\r\nfile:///tmp/c\r\n");
    }
}
