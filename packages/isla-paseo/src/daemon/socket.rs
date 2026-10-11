//! The WebSocket to the daemon, over TCP or its Unix socket: the
//! handshake at `/ws` with no Origin (the daemon admits non-browser
//! clients), then short read timeouts so one thread can both read frames
//! and serve the island's requests.

use std::io::{self, Read, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::os::unix::net::UnixStream;
use std::time::Duration;

use anyhow::{Context, Result, anyhow};
use tungstenite::{HandshakeError, WebSocket};

use super::endpoint::Listen;

pub enum Stream {
    Tcp(TcpStream),
    Unix(UnixStream),
}

impl Stream {
    pub fn set_read_timeout(&self, timeout: Option<Duration>) -> io::Result<()> {
        match self {
            Stream::Tcp(s) => s.set_read_timeout(timeout),
            Stream::Unix(s) => s.set_read_timeout(timeout),
        }
    }
}

impl Read for Stream {
    fn read(&mut self, buf: &mut [u8]) -> io::Result<usize> {
        match self {
            Stream::Tcp(s) => s.read(buf),
            Stream::Unix(s) => s.read(buf),
        }
    }
}

impl Write for Stream {
    fn write(&mut self, buf: &[u8]) -> io::Result<usize> {
        match self {
            Stream::Tcp(s) => s.write(buf),
            Stream::Unix(s) => s.write(buf),
        }
    }

    fn flush(&mut self) -> io::Result<()> {
        match self {
            Stream::Tcp(s) => s.flush(),
            Stream::Unix(s) => s.flush(),
        }
    }
}

pub type Socket = WebSocket<Stream>;

/// How long one read waits before the loop serves requests again.
pub const POLL: Duration = Duration::from_millis(100);
const CONNECT: Duration = Duration::from_secs(3);

/// Opens the socket and runs the handshake (5 s at most), then switches
/// to the short polling timeout.
pub fn connect(listen: &Listen) -> Result<Socket> {
    let (stream, url) = match listen {
        Listen::Tcp(addr) => {
            let target = addr.to_socket_addrs()?.next().ok_or_else(|| anyhow!("no address for `{addr}`"))?;
            let tcp =
                TcpStream::connect_timeout(&target, CONNECT).with_context(|| format!("connect {addr}"))?;
            tcp.set_nodelay(true)?;
            (Stream::Tcp(tcp), format!("ws://{addr}/ws"))
        }
        Listen::Unix(path) => {
            let unix = UnixStream::connect(path).with_context(|| format!("connect {}", path.display()))?;
            (Stream::Unix(unix), "ws://localhost/ws".to_owned())
        }
    };
    stream.set_read_timeout(Some(Duration::from_secs(5)))?;
    let (socket, _) = tungstenite::client::client(url.as_str(), stream).map_err(|error| match error {
        HandshakeError::Interrupted(_) => anyhow!("handshake timed out"),
        HandshakeError::Failure(error) => anyhow!("handshake: {error}"),
    })?;
    socket.get_ref().set_read_timeout(Some(POLL))?;
    Ok(socket)
}

/// A read that only timed out: the loop goes on.
pub fn idle(error: &tungstenite::Error) -> bool {
    matches!(error, tungstenite::Error::Io(e) if matches!(e.kind(), io::ErrorKind::WouldBlock | io::ErrorKind::TimedOut))
}
