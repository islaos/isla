//! One `restic mount <path>`: spawned from a thread that lives as long as
//! the core with PR_SET_PDEATHSIG (SIGINT, which unmounts), ready once it
//! prints "Now serving the repository", stopped by SIGINT and then a lazy
//! unmount when the folder is still mounted; when idle, only once a plain
//! unmount succeeds (none while a file in it is open).

use std::io::{BufRead, BufReader, Read};
use std::path::{Path, PathBuf};
use std::process::{Child, Stdio};
use std::sync::mpsc::{self, Receiver, Sender};
use std::time::{Duration, Instant};

use anyhow::Result;

use super::super::super::preview::{die_with_core, spawn_lasting};
use super::super::{Restic, Said};
use super::{Served, prepare, unmount, unmount_unless_busy};

/// How long restic has to say it serves.
const START_TIMEOUT: Duration = Duration::from_secs(20);
/// How long a stopping restic has to unmount and end.
const STOP_TIMEOUT: Duration = Duration::from_secs(5);
const SERVING: &str = "Now serving the repository";

struct Mounted {
    child: Child,
    path: PathBuf,
}

impl Served for Mounted {
    fn alive(&mut self) -> bool {
        matches!(self.child.try_wait(), Ok(None))
    }

    fn stop(&mut self) {
        // SAFETY: plain syscall on our own child's pid.
        unsafe { libc::kill(self.child.id() as libc::pid_t, libc::SIGINT) };
        let deadline = Instant::now() + STOP_TIMEOUT;
        while matches!(self.child.try_wait(), Ok(None)) && Instant::now() < deadline {
            std::thread::sleep(Duration::from_millis(50));
        }
        unmount(&self.path);
        let _ = self.child.kill();
        let _ = self.child.wait();
    }

    fn release(&mut self) -> bool {
        // A lazy unmount would cut off a copy or a player reading from it.
        if !unmount_unless_busy(&self.path) {
            return false;
        }
        self.stop();
        true
    }
}

/// A stdout or a stderr line.
enum Line {
    Out(String),
    Err(String),
}

fn forward(stream: impl Read + Send + 'static, tx: Sender<Line>, wrap: fn(String) -> Line) {
    std::thread::spawn(move || {
        for line in BufReader::new(stream).lines().map_while(Result::ok) {
            // Read to the end even when nobody listens, so restic never
            // blocks on a full pipe.
            let _ = tx.send(wrap(line));
        }
    });
}

/// Starts `restic mount <path>` on `remote`'s repository and waits until
/// it serves.
pub fn start(remote: &str, path: &Path) -> Result<Box<dyn Served>> {
    let restic = Restic::for_remote(remote)?;
    prepare(path)?;
    let mut cmd = restic.command(&[std::ffi::OsStr::new("mount"), path.as_os_str()]);
    cmd.stdout(Stdio::piped()).stderr(Stdio::piped());
    die_with_core(&mut cmd, libc::SIGINT);
    let mut child = spawn_lasting(cmd).map_err(|e| anyhow::anyhow!("cannot run restic: {e}"))?;
    let (tx, rx) = mpsc::channel();
    forward(child.stdout.take().expect("piped"), tx.clone(), Line::Out);
    forward(child.stderr.take().expect("piped"), tx, Line::Err);
    let mut mounted = Mounted { child, path: path.to_owned() };
    let said = match wait_serving(&rx) {
        Ok(()) => return Ok(Box::new(mounted)),
        Err(said) => said,
    };
    let exited = !mounted.alive();
    mounted.stop();
    let code = mounted.child.try_wait().ok().flatten().and_then(|status| status.code());
    let otherwise = if exited { "restic mount exited" } else { "restic mount did not start in 20 s" };
    Err(said.failure(if exited { code } else { None }, otherwise).into())
}

/// Ok once restic serves; else what it said on stderr.
fn wait_serving(lines: &Receiver<Line>) -> Result<(), Said> {
    let deadline = Instant::now() + START_TIMEOUT;
    let mut said = Said::default();
    loop {
        match lines.recv_timeout(deadline.saturating_duration_since(Instant::now())) {
            Ok(Line::Out(line)) if line.contains(SERVING) => return Ok(()),
            Ok(Line::Out(_)) => {}
            Ok(Line::Err(line)) => said.note(&line),
            Err(_) => return Err(said),
        }
    }
}
