//! Launching apps detached from the island, each in its own transient
//! systemd scope when a user manager runs, so they outlive the island, and
//! without the island's GPU pins (shell/services/core/AppLaunch.qml says why).

use std::os::unix::process::CommandExt;
use std::path::Path;
use std::process::{Command, Stdio};

use anyhow::{Result, anyhow};

use super::super::sys;

/// Whether a systemd user manager runs for us to put apps in scopes.
fn user_manager() -> bool {
    std::env::var_os("XDG_RUNTIME_DIR")
        .map(|dir| Path::new(&dir).join("systemd/private").exists())
        .unwrap_or(false)
}

fn detached(program: &str) -> Command {
    let mut cmd = Command::new(program);
    cmd.stdin(Stdio::null()).stdout(Stdio::null()).stderr(Stdio::null()).current_dir(crate::entry::home());
    cmd.env_remove("__EGL_VENDOR_LIBRARY_FILENAMES").env_remove("VK_DRIVER_FILES");
    // SAFETY: setsid is async-signal-safe; it only detaches the child from
    // our session so the island's signals never reach it.
    unsafe {
        cmd.pre_exec(|| {
            libc::setsid();
            Ok(())
        });
    }
    cmd
}

/// Starts `argv` in its own transient scope (or detached when there is no
/// user manager); a thread reaps it.
pub fn launch(argv: &[String]) -> Result<()> {
    let (program, rest) = argv.split_first().ok_or_else(|| anyhow!("empty command"))?;
    let child = if user_manager() {
        detached("systemd-run")
            .args(["--user", "--scope", "--collect", "--quiet", "--"])
            .args(argv)
            .spawn()
            .or_else(|_| detached(program).args(rest).spawn())
    } else {
        detached(program).args(rest).spawn()
    };
    let mut child = child.map_err(|e| anyhow!("cannot start {program}: {}", sys::io_msg(&e)))?;
    std::thread::spawn(move || {
        let _ = child.wait();
    });
    Ok(())
}
