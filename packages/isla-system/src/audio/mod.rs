//! The Sound page's sound cards: runs pw-dump off the island's GUI thread and answers only the cards and the running rate. PROTOCOL.md, "Sound cards".

mod cards;
#[cfg(test)]
mod tests;

use std::io::Read;
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

use crate::proto::Req;

/// How long pw-dump may take: a wedged PipeWire never answers.
const LIMIT: Duration = Duration::from_secs(5);

/// Handles `audioCards`; anything else comes back.
pub fn handle(req: Req) -> Result<(), Req> {
    if req.cmd != "audioCards" {
        return Err(req);
    }
    std::thread::spawn(move || req.ok(read()));
    Ok(())
}

/// pw-dump's cards and rate. `ISLA_PW_DUMP` stands in for pw-dump (the
/// sandbox's `tools/audio/fake-pw-cards.sh`). A pw-dump that cannot run,
/// takes longer than `LIMIT` (killed) or prints no JSON is no cards, as
/// the island showed before; its stderr goes to the island's log.
fn read() -> serde_json::Value {
    let command =
        std::env::var("ISLA_PW_DUMP").ok().filter(|c| !c.is_empty()).unwrap_or_else(|| "pw-dump".into());
    match run(&command) {
        Ok(out) => cards::summary(&out),
        Err(error) => {
            eprintln!("isla-system: {command}: {error}");
            cards::summary(b"")
        }
    }
}

/// `command`'s stdout, killed after `LIMIT`. A non-zero exit is logged and
/// its output still used.
fn run(command: &str) -> Result<Vec<u8>, String> {
    let mut child = Command::new(command)
        .stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::inherit())
        .spawn()
        .map_err(|error| error.to_string())?;
    let mut stdout = child.stdout.take().expect("piped stdout");
    let reader = std::thread::spawn(move || {
        let mut out = Vec::new();
        let _ = stdout.read_to_end(&mut out);
        out
    });
    let start = Instant::now();
    let status = loop {
        match child.try_wait() {
            Ok(Some(status)) => break status,
            Ok(None) if start.elapsed() < LIMIT => std::thread::sleep(Duration::from_millis(20)),
            _ => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(format!("timed out after {} s, killed", LIMIT.as_secs()));
            }
        }
    };
    if !status.success() {
        eprintln!("isla-system: {command} exited with {status}");
    }
    Ok(reader.join().unwrap_or_default())
}
