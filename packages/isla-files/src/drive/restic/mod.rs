//! restic on an account's packed repository (PROTOCOL.md, "Packed
//! backups"): `ISLA_RESTIC`, else `restic`, with the repository
//! (`rclone:<remote>:Backup/Packed`, or `ISLA_RESTIC_LOCAL/<remote>`), the
//! password file of `ISLA_RESTIC_PASSWORD_FILE`, rclone's options and
//! `/run/wrappers/bin` first on PATH; short commands, long ones whose JSON
//! lines report progress, the repository made on first use (one maker at
//! a time per account), and stale locks removed.

mod failure;
pub mod json;
pub mod mount;
#[cfg(test)]
mod tests;

use std::ffi::{OsStr, OsString};
use std::fs::File;
use std::io::{BufRead, BufReader, Read};
use std::os::fd::AsRawFd;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::mpsc::{self, RecvTimeoutError, Sender};
use std::time::Duration;

use super::rclone::{self, Ended, Failure};
use json::Out;

pub use failure::Said;
#[cfg(test)]
pub use failure::WRONG_PASSWORD;
pub use mount::handle;

/// The repository's folder in every account.
pub const REPOSITORY_DIR: &str = "Backup/Packed";
pub const NO_PASSWORD: &str = "Packed backups need a repository password";
/// What rclone runs as for restic's `rclone:` backend.
const RCLONE_ARGS: &str = "rclone.args=serve restic --stdio --drive-stop-on-upload-limit";
/// The setuid wrappers (fusermount3) on NixOS.
const WRAPPERS: &str = "/run/wrappers/bin";
/// How often a long command checks whether it should stop.
const POLL: Duration = Duration::from_millis(200);

/// One account's repository and how to reach it.
#[derive(Clone, Debug)]
pub struct Restic {
    pub bin: OsString,
    pub repository: String,
    pub password_file: PathBuf,
    /// rclone, for the `rclone:` backend; `None` for a local folder.
    pub rclone: Option<OsString>,
    /// `RESTIC_CACHE_DIR`; `None` for restic's own (tests set it).
    pub cache: Option<PathBuf>,
    /// The lock file making the repository one run at a time.
    pub init_lock: PathBuf,
}

/// What a short command did.
pub struct Exec {
    pub code: Option<i32>,
    pub stdout: String,
    pub said: Said,
}

enum Line {
    Out(String),
    Err(String),
}

impl Restic {
    /// `remote`'s repository, as the environment says.
    pub fn for_remote(remote: &str) -> Result<Restic, Failure> {
        let password_file = password_file().ok_or_else(|| Failure::Error(NO_PASSWORD.into()))?;
        let bin =
            std::env::var_os("ISLA_RESTIC").filter(|b| !b.is_empty()).unwrap_or_else(|| "restic".into());
        let local = std::env::var_os("ISLA_RESTIC_LOCAL").map(PathBuf::from).filter(|d| d.is_absolute());
        let (repository, rclone) = match local {
            Some(dir) => (dir.join(remote).to_string_lossy().into_owned(), None),
            None => (format!("rclone:{remote}:{REPOSITORY_DIR}"), Some(rclone::binary())),
        };
        let init_lock = super::backup::state_dir().join(format!(".packed-{remote}.lock"));
        Ok(Restic { bin, repository, password_file, rclone, cache: None, init_lock })
    }

    /// `restic ARGS` with its environment and stdin closed.
    pub fn command<S: AsRef<OsStr>>(&self, args: &[S]) -> Command {
        let mut cmd = Command::new(&self.bin);
        if let Some(rclone) = &self.rclone {
            let mut program = OsString::from("rclone.program=");
            program.push(rclone);
            cmd.arg("-o").arg(program).args(["-o", RCLONE_ARGS]);
        }
        cmd.args(args)
            .stdin(Stdio::null())
            .env("RESTIC_REPOSITORY", &self.repository)
            .env("RESTIC_PASSWORD_FILE", &self.password_file)
            .env("PATH", wrapped_path());
        for key in ["RESTIC_PASSWORD", "RESTIC_PASSWORD_COMMAND", "RESTIC_REPOSITORY_FILE"] {
            cmd.env_remove(key);
        }
        if let Some(cache) = &self.cache {
            cmd.env("RESTIC_CACHE_DIR", cache);
        }
        cmd
    }

    /// Runs a short command.
    pub fn exec<S: AsRef<OsStr>>(&self, args: &[S]) -> Result<Exec, Failure> {
        let out = self.command(args).output().map_err(|e| cannot_run(&e))?;
        let mut said = Said::default();
        String::from_utf8_lossy(&out.stderr).lines().for_each(|line| said.note(line));
        Ok(Exec { code: out.status.code(), stdout: String::from_utf8_lossy(&out.stdout).into_owned(), said })
    }

    /// Runs a short command and returns its stdout.
    pub fn output<S: AsRef<OsStr>>(&self, args: &[S]) -> Result<String, Failure> {
        let exec = self.exec(args)?;
        match exec.code {
            Some(0) => Ok(exec.stdout),
            code => Err(exec.said.failure(code, "restic failed")),
        }
    }

    /// Whether the repository exists (`restic cat config`).
    pub fn exists(&self) -> Result<bool, Failure> {
        let exec = self.exec(&["cat", "config", "--json"])?;
        match exec.code {
            Some(0) => Ok(true),
            code if exec.said.missing_repository(code) => Ok(false),
            code => Err(exec.said.failure(code, "restic cannot open the repository")),
        }
    }
}

mod long;
mod plumbing;
#[cfg(test)]
pub use plumbing::local;
use plumbing::*;

mod env;
pub use env::*;
