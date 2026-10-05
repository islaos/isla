//! Finding eSCL scanners on the network by running avahi-browse on
//! `_uscan._tcp` until its answer settles.

use std::collections::HashSet;
use std::io::{BufRead, BufReader};
use std::process::{ChildStdout, Command, Stdio};
use std::sync::mpsc;
use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow};

use super::avahi::{Scanner, parse_avahi};

/// Browses `_uscan._tcp` and returns the scanners found. avahi-browse runs
/// without `-t`: a sleeping device can take several seconds to answer the
/// resolve, and `-t` gives up on it. It stops once every service seen is
/// resolved, when nothing shows up at all, or at a deadline.
pub fn discover() -> Result<Vec<Scanner>> {
    let bin = ["avahi-browse", "/run/current-system/sw/bin/avahi-browse"]
        .into_iter()
        .find(|b| b.starts_with('/') || on_path(b))
        .ok_or_else(|| anyhow!("avahi-browse is not installed"))?;
    let mut child = Command::new(bin)
        .args(["-rp", "_uscan._tcp"])
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()
        .context("running avahi-browse")?;
    let stdout = child.stdout.take().context("avahi-browse stdout")?;
    let lines = collect(&read_lines(stdout));
    let _ = child.kill();
    let _ = child.wait();
    Ok(parse_avahi(&lines))
}

fn on_path(bin: &str) -> bool {
    std::env::var_os("PATH")
        .is_some_and(|path| std::env::split_paths(&path).any(|dir| dir.join(bin).is_file()))
}

/// Forwards the lines of `stdout` from a thread of their own, so reading
/// can time out.
fn read_lines(stdout: ChildStdout) -> mpsc::Receiver<String> {
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || {
        for line in BufReader::new(stdout).lines().map_while(Result::ok) {
            if tx.send(line).is_err() {
                break;
            }
        }
    });
    rx
}

/// Services avahi-browse has seen (`+`) and resolved (`=`) so far.
#[derive(Default)]
struct Browse {
    browsed: HashSet<String>,
    resolved: HashSet<String>,
}

impl Browse {
    fn note(&mut self, line: &str) {
        let fields: Vec<&str> = line.splitn(5, ';').collect();
        if fields.len() >= 4 {
            match fields[0] {
                "+" => drop(self.browsed.insert(fields[3].to_owned())),
                "=" => drop(self.resolved.insert(fields[3].to_owned())),
                _ => {}
            }
        }
    }

    /// Whether to stop, `elapsed` since the start and `quiet` since the
    /// last line.
    fn done(&self, elapsed: Duration, quiet: Duration) -> bool {
        let settled = !self.browsed.is_empty()
            && self.browsed.is_subset(&self.resolved)
            && quiet > Duration::from_millis(400);
        elapsed > Duration::from_secs(12)
            || settled
            || (self.browsed.is_empty() && elapsed > Duration::from_secs(3))
    }
}

/// Gathers avahi-browse lines until the browse is done or the output ends.
fn collect(rx: &mpsc::Receiver<String>) -> Vec<String> {
    let started = Instant::now();
    let mut lines = Vec::new();
    let mut browse = Browse::default();
    let mut last = Instant::now();
    while !browse.done(started.elapsed(), last.elapsed()) {
        match rx.recv_timeout(Duration::from_millis(100)) {
            Ok(line) => {
                last = Instant::now();
                browse.note(&line);
                lines.push(line);
            }
            Err(mpsc::RecvTimeoutError::Timeout) => {}
            Err(mpsc::RecvTimeoutError::Disconnected) => break,
        }
    }
    lines
}
