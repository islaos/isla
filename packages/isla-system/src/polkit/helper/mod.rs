//! One conversation with polkit's helper, as libpolkit-agent-1 holds it
//! (polkitagentsession.c): the socket-activated helper at
//! `/run/polkit/agent-helper.socket` (the user's name, then the cookie),
//! else the setuid `/run/wrappers/bin/polkit-agent-helper-1 USER` (the
//! cookie on stdin). Each line it writes goes to the request's inputs; each
//! response goes back as one line. The helper runs PAM and, on success,
//! tells polkitd itself: the agent only relays.
//!
//! Inside an isla-sandbox the real helper is never used (it would run the
//! user's real PAM): only `ISLA_POLKIT_HELPER`, a fake that speaks the same
//! protocol, and only behind the sandbox's fence (`sandbox.rs`). Outside a
//! sandbox that variable is ignored.

pub mod lines;
mod source;

pub use source::{Source, source};

use std::io::{BufReader, Read, Write};
use std::os::unix::net::UnixStream;
use std::path::Path;
use std::process::{Child, Command, Stdio};
use std::sync::mpsc::Sender;

use zeroize::Zeroizing;

use super::queue::Input;

const SOCKET: &str = "/run/polkit/agent-helper.socket";
const WRAPPER: &str = "/run/wrappers/bin/polkit-agent-helper-1";

pub struct Session {
    writer: Box<dyn Write + Send>,
    child: Option<Child>,
    stream: Option<UnixStream>,
}

impl Session {
    /// Starts session `session` for `user` on request `cookie`; its lines
    /// go to `inputs` from a thread of its own.
    pub fn open(
        source: &Source,
        user: &str,
        cookie: &str,
        session: u64,
        inputs: Sender<Input>,
    ) -> std::io::Result<Session> {
        let opened = match source {
            Source::Real if Path::new(SOCKET).exists() => match connect(Path::new(SOCKET), user) {
                Ok(pair) => pair,
                Err(error) => {
                    eprintln!("isla-system: polkit: helper socket: {error}; the setuid helper instead");
                    spawn(Path::new(WRAPPER), user)?
                }
            },
            Source::Real => spawn(Path::new(WRAPPER), user)?,
            Source::Fake(path) => spawn(path, user)?,
            Source::Refused => return Err(std::io::Error::other("no polkit helper in this sandbox")),
        };
        start(opened, cookie, session, inputs)
    }

    /// Writes one response line. The buffer holding it is zeroed on drop.
    pub fn respond(&mut self, response: &str) -> std::io::Result<()> {
        let mut line = Zeroizing::new(Vec::with_capacity(response.len() + 1));
        line.extend_from_slice(response.as_bytes());
        line.push(b'\n');
        self.writer.write_all(&line)?;
        self.writer.flush()
    }
}

impl Drop for Session {
    /// Ends the helper: the socket closes, a spawned helper is killed and
    /// reaped (its real uid is the user's, setuid or not).
    fn drop(&mut self) {
        if let Some(stream) = &self.stream {
            let _ = stream.shutdown(std::net::Shutdown::Both);
        }
        if let Some(mut child) = self.child.take() {
            let _ = child.kill();
            let _ = child.wait();
        }
    }
}

type Opened = (Session, Box<dyn Read + Send>);

/// The cookie, then the helper's lines to `inputs` from a thread of their
/// own.
fn start(
    (mut session, reader): Opened,
    cookie: &str,
    number: u64,
    inputs: Sender<Input>,
) -> std::io::Result<Session> {
    session.writer.write_all(format!("{cookie}\n").as_bytes())?;
    std::thread::spawn(move || read(reader, number, &inputs));
    Ok(session)
}

/// The socket-activated helper: the user's name first, as libpolkit does.
fn connect(path: &Path, user: &str) -> std::io::Result<Opened> {
    let mut stream = UnixStream::connect(path)?;
    stream.write_all(format!("{user}\n").as_bytes())?;
    let reader = stream.try_clone()?;
    let writer = stream.try_clone()?;
    Ok((Session { writer: Box::new(writer), child: None, stream: Some(stream) }, Box::new(reader)))
}

fn spawn(path: &Path, user: &str) -> std::io::Result<Opened> {
    let mut child = Command::new(path)
        .arg(user)
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::null())
        .spawn()?;
    let (Some(stdin), Some(stdout)) = (child.stdin.take(), child.stdout.take()) else {
        let _ = child.kill();
        let _ = child.wait();
        return Err(std::io::Error::other("the helper has no pipes"));
    };
    Ok((Session { writer: Box::new(stdin), child: Some(child), stream: None }, Box::new(stdout)))
}

/// Relays the helper's lines until it ends or breaks; the last one sent is
/// always SUCCESS, FAILURE or Broken.
fn read(reader: Box<dyn Read + Send>, session: u64, inputs: &Sender<Input>) {
    let mut reader = BufReader::new(reader);
    loop {
        let line = lines::next(&mut reader);
        let last = matches!(line, lines::Line::Success | lines::Line::Failure | lines::Line::Broken);
        if inputs.send(Input::Line(session, line)).is_err() || last {
            return;
        }
    }
}

#[cfg(test)]
mod tests;
