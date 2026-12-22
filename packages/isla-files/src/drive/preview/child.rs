//! One `rclone serve http` process: a random token in its base URL (in
//! `RCLONE_BASEURL`, which only its owner can read, never on the command
//! line), the port read from its "HTTP Server started on [...]" line, and
//! death with the core (PR_SET_PDEATHSIG, from a thread that lives as
//! long as it).

use std::ffi::OsStr;
use std::io::{self, BufRead, BufReader, Read};
use std::os::unix::process::CommandExt;
use std::process::{Child, Command, Stdio};
use std::sync::mpsc::{self, RecvTimeoutError, Sender};
use std::sync::{LazyLock, Mutex};
use std::time::{Duration, Instant};

use super::super::rclone::{self, Failure};
use crate::fs::sys::lock;

/// How long rclone has to say it listens; longer in tests, where a busy
/// CI machine can take that long to run the fake one.
const START_TIMEOUT: Duration = Duration::from_secs(if cfg!(test) { 60 } else { 15 });

const STARTED: &str = "HTTP Server started on [";

/// A running server; dropping it stops it.
pub struct Server {
    process: Child,
    pub port: u16,
    pub token: String,
}

impl Server {
    /// `http://127.0.0.1:<port>/<token>/`.
    pub fn base(&self) -> String {
        format!("http://127.0.0.1:{}/{}/", self.port, self.token)
    }

    pub fn alive(&mut self) -> bool {
        matches!(self.process.try_wait(), Ok(None))
    }
}

impl Drop for Server {
    fn drop(&mut self) {
        let _ = self.process.kill();
        let _ = self.process.wait();
    }
}

/// 32 hex digits from the kernel's random source.
pub fn token() -> io::Result<String> {
    let mut bytes = [0u8; 16];
    std::fs::File::open("/dev/urandom")?.read_exact(&mut bytes)?;
    Ok(bytes.iter().map(|b| format!("{b:02x}")).collect())
}

/// The port in rclone's "HTTP Server started on [http://host:port/...]".
pub fn started_port(line: &str) -> Option<u16> {
    let urls = line.split_once(STARTED)?.1.rsplit_once(']')?.0;
    let url = urls.split([',', ' ']).next()?;
    let host = url.split_once("://")?.1.split('/').next()?;
    host.rsplit_once(':')?.1.parse().ok()
}

/// Starts `bin serve http <remote>:` and waits for its port.
pub fn start(bin: &OsStr, remote: &str) -> Result<Server, Failure> {
    let token = token().map_err(|e| Failure::Error(format!("no random token: {e}")))?;
    let mut cmd = Command::new(bin);
    cmd.args(["serve", "http", &format!("{remote}:"), "--addr", "127.0.0.1:0"])
        .args(["--read-only", "--vfs-cache-mode", "off"])
        .env("RCLONE_BASEURL", format!("/{token}"))
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::piped());
    die_with_core(&mut cmd, libc::SIGTERM);
    let mut process = spawn_lasting(cmd).map_err(|e| Failure::Error(format!("cannot run rclone: {e}")))?;
    let lines = read_lines(process.stderr.take().expect("piped"));
    let mut server = Server { process, port: 0, token };
    match wait_port(&lines, &server.token) {
        Ok(port) => {
            server.port = port;
            Ok(server)
        }
        Err(said) => {
            let exited = !server.alive();
            drop(server);
            let otherwise = if exited { "rclone serve exited" } else { "rclone serve did not start in time" };
            Err(rclone::failure_of(said.iter().map(String::as_str), otherwise))
        }
    }
}

/// The port once rclone reports it; else everything it said but the lines
/// holding the token (the started line), which reach no error message.
fn wait_port(lines: &mpsc::Receiver<String>, token: &str) -> Result<u16, Vec<String>> {
    let deadline = Instant::now() + START_TIMEOUT;
    let mut said = Vec::new();
    loop {
        match lines.recv_timeout(deadline.saturating_duration_since(Instant::now())) {
            Ok(line) => match started_port(&line) {
                Some(port) => return Ok(port),
                None if line.contains(token) => {}
                None => said.push(line),
            },
            Err(RecvTimeoutError::Timeout | RecvTimeoutError::Disconnected) => return Err(said),
        }
    }
}

/// stderr's lines, read for as long as rclone writes (so it never blocks
/// on a full pipe), sent while someone listens.
fn read_lines(stderr: impl Read + Send + 'static) -> mpsc::Receiver<String> {
    let (tx, rx) = mpsc::channel();
    std::thread::spawn(move || {
        for line in BufReader::new(stderr).lines().map_while(Result::ok) {
            let _ = tx.send(line);
        }
    });
    rx
}

type Spawn = (Command, Sender<io::Result<Child>>);

/// Makes `cmd`'s process get `signal` when the core dies.
pub(in crate::drive) fn die_with_core(cmd: &mut Command, signal: libc::c_int) {
    let parent = std::process::id() as libc::pid_t;
    // SAFETY: prctl and getppid are async-signal-safe. The check catches a
    // core that died before prctl took effect.
    unsafe {
        cmd.pre_exec(move || {
            if libc::prctl(libc::PR_SET_PDEATHSIG, signal) != 0 {
                return Err(io::Error::last_os_error());
            }
            if libc::getppid() != parent {
                return Err(io::Error::from_raw_os_error(libc::ESRCH));
            }
            Ok(())
        });
    }
}

/// Spawns `cmd` from a thread that never ends: PR_SET_PDEATHSIG fires when
/// the forking thread exits, and request threads exit right after replying.
pub(in crate::drive) fn spawn_lasting(cmd: Command) -> io::Result<Child> {
    static KEEPER: LazyLock<Mutex<Sender<Spawn>>> = LazyLock::new(|| {
        let (tx, rx) = mpsc::channel::<Spawn>();
        std::thread::spawn(move || {
            for (mut cmd, reply) in rx {
                let _ = reply.send(cmd.spawn());
            }
        });
        Mutex::new(tx)
    });
    let (tx, rx) = mpsc::channel();
    lock(&KEEPER).send((cmd, tx)).map_err(|_| io::Error::other("the spawning thread is gone"))?;
    rx.recv().map_err(|_| io::Error::other("the spawning thread is gone"))?
}
