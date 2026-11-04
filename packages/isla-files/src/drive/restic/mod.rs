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

/// The password file, when `ISLA_RESTIC_PASSWORD_FILE` names one that is
/// not empty.
pub fn password_file() -> Option<PathBuf> {
    let file = PathBuf::from(std::env::var_os("ISLA_RESTIC_PASSWORD_FILE").filter(|f| !f.is_empty())?);
    std::fs::metadata(&file).is_ok_and(|meta| meta.is_file() && meta.len() > 0).then_some(file)
}

/// Whether packed backups can be made (`driveBackups`' `packed`).
pub fn available() -> bool {
    password_file().is_some()
}

/// PATH with the setuid wrappers first.
pub fn wrapped_path() -> OsString {
    let mut path = OsString::from(WRAPPERS);
    if let Some(rest) = std::env::var_os("PATH").filter(|p| !p.is_empty()) {
        path.push(":");
        path.push(rest);
    }
    path
}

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

    /// Makes the repository unless it exists. Two first runs on one
    /// account would each make one (Drive allows two folders of one name),
    /// so the maker holds `init_lock` and looks again under it.
    pub fn ensure(&self) -> Result<(), Failure> {
        if self.exists()? {
            return Ok(());
        }
        let _held = lock_waiting(&self.init_lock)
            .map_err(|e| Failure::Error(format!("cannot lock {}: {e}", self.init_lock.display())))?;
        if !self.exists()? {
            self.output(&["init", "--json"])?;
        }
        Ok(())
    }

    /// Removes the repository's stale locks (`restic unlock`: those over
    /// 30 minutes old or of a process gone from this machine), never one
    /// a live restic holds; a failure changes nothing.
    pub fn unlock(&self) {
        let _ = self.exec(&["unlock"]);
    }

    /// Runs a long command, handing each stdout line to `on_out`; once
    /// `stop` says so, sends restic SIGINT (it removes its lock and ends).
    pub fn run_json<S: AsRef<OsStr>>(
        &self,
        args: &[S],
        on_out: &mut dyn FnMut(Out),
        stop: &dyn Fn() -> bool,
    ) -> Ended {
        let spawned = self.command(args).stdout(Stdio::piped()).stderr(Stdio::piped()).spawn();
        let mut child = match spawned {
            Ok(child) => child,
            Err(e) => return Ended::Failed(cannot_run(&e)),
        };
        let (tx, rx) = mpsc::channel();
        forward(child.stdout.take().expect("piped"), tx.clone(), Line::Out);
        forward(child.stderr.take().expect("piped"), tx, Line::Err);
        let mut said = Said::default();
        let mut stopping = false;
        loop {
            match rx.recv_timeout(POLL) {
                Ok(Line::Out(line)) => on_out(Out::parse(&line)),
                Ok(Line::Err(line)) => said.note(&line),
                Err(RecvTimeoutError::Timeout) => {}
                Err(RecvTimeoutError::Disconnected) => break,
            }
            if !stopping && stop() {
                stopping = true;
                // SAFETY: plain syscall on our own child's pid.
                unsafe { libc::kill(child.id() as libc::pid_t, libc::SIGINT) };
            }
        }
        match child.wait() {
            _ if stopping || stop() => Ended::Stopped,
            Ok(status) if status.success() => Ended::Done,
            Ok(status) => Ended::Failed(said.failure(status.code(), &format!("restic exited with {status}"))),
            Err(e) => Ended::Failed(Failure::Error(format!("restic: {e}"))),
        }
    }
}

/// A local repository in `dir` (`repo`, its cache in `cache`) with a
/// test password: the real restic, never the account's or the user's
/// cache.
#[cfg(test)]
pub fn local(dir: &std::path::Path) -> Restic {
    let password_file = dir.join("password");
    std::fs::write(&password_file, "test password").unwrap();
    Restic {
        bin: "restic".into(),
        repository: dir.join("repo").to_string_lossy().into_owned(),
        password_file,
        rclone: None,
        cache: Some(dir.join("cache")),
        init_lock: dir.join("init.lock"),
    }
}

/// Takes the lock file at `path` (made 0600 with its folder), waiting for
/// its holder; held until the file drops.
fn lock_waiting(path: &Path) -> std::io::Result<File> {
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)?;
    }
    let file = std::fs::OpenOptions::new().write(true).create(true).truncate(false).mode(0o600).open(path)?;
    // SAFETY: plain syscall on a descriptor we own.
    if unsafe { libc::flock(file.as_raw_fd(), libc::LOCK_EX) } != 0 {
        return Err(std::io::Error::last_os_error());
    }
    Ok(file)
}

fn cannot_run(error: &std::io::Error) -> Failure {
    Failure::Error(format!("cannot run restic: {error}"))
}

/// Sends `stream`'s lines, as `wrap` makes them, until it closes.
fn forward(stream: impl Read + Send + 'static, tx: Sender<Line>, wrap: fn(String) -> Line) {
    std::thread::spawn(move || {
        for line in BufReader::new(stream).lines().map_while(Result::ok) {
            if tx.send(wrap(line)).is_err() {
                break;
            }
        }
    });
}
