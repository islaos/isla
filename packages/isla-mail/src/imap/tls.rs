//! The TLS stream IMAP runs on: rustls (ring) over TCP, Mozilla's roots.

use std::fmt;
use std::io::{Read, Result, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::sync::{Arc, LazyLock};
use std::time::Duration;

use rustls::pki_types::ServerName;
use rustls::{ClientConfig, ClientConnection, RootCertStore, StreamOwned};

/// Connecting and every read give up after this long (IDLE sets its own).
pub const TIMEOUT: Duration = Duration::from_secs(60);
const CONNECT: Duration = Duration::from_secs(15);

static CONFIG: LazyLock<Option<Arc<ClientConfig>>> = LazyLock::new(|| {
    let roots = RootCertStore { roots: webpki_roots::TLS_SERVER_ROOTS.to_vec() };
    let config = ClientConfig::builder_with_provider(Arc::new(rustls::crypto::ring::default_provider()))
        .with_safe_default_protocol_versions()
        .ok()?
        .with_root_certificates(roots)
        .with_no_client_auth();
    Some(Arc::new(config))
});

pub struct Tls(StreamOwned<ClientConnection, TcpStream>);

impl fmt::Debug for Tls {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str("Tls")
    }
}

impl Read for Tls {
    fn read(&mut self, buf: &mut [u8]) -> Result<usize> {
        self.0.read(buf)
    }
}

impl Write for Tls {
    fn write(&mut self, buf: &[u8]) -> Result<usize> {
        self.0.write(buf)
    }

    fn flush(&mut self) -> Result<()> {
        self.0.flush()
    }
}

impl ::imap::extensions::idle::SetReadTimeout for Tls {
    fn set_read_timeout(&mut self, timeout: Option<Duration>) -> ::imap::Result<()> {
        // A session never reads without a limit: back to the default.
        self.0.sock.set_read_timeout(timeout.or(Some(TIMEOUT))).map_err(::imap::Error::Io)
    }
}

/// A TLS connection to `host:port`; any failure is an I/O error.
pub fn connect(host: &str, port: u16) -> Result<Tls> {
    let config = CONFIG.clone().ok_or_else(|| std::io::Error::other("TLS setup failed"))?;
    let mut last = std::io::Error::other(format!("{host}: no address"));
    for address in (host, port).to_socket_addrs()? {
        match TcpStream::connect_timeout(&address, CONNECT) {
            Ok(tcp) => {
                tcp.set_read_timeout(Some(TIMEOUT))?;
                tcp.set_write_timeout(Some(TIMEOUT))?;
                keepalive(&tcp)?;
                let name = ServerName::try_from(host.to_owned()).map_err(std::io::Error::other)?;
                let tls = ClientConnection::new(config, name).map_err(std::io::Error::other)?;
                return Ok(Tls(StreamOwned::new(tls, tcp)));
            }
            Err(error) => last = error,
        }
    }
    Err(last)
}

/// TCP keepalive: a connection that died under a suspend or a network
/// change is noticed in about two minutes, not at the next write.
fn keepalive(tcp: &TcpStream) -> Result<()> {
    use rustix::net::sockopt;
    sockopt::set_socket_keepalive(tcp, true)?;
    sockopt::set_tcp_keepidle(tcp, Duration::from_secs(60))?;
    sockopt::set_tcp_keepintvl(tcp, Duration::from_secs(15))?;
    sockopt::set_tcp_keepcnt(tcp, 4)?;
    Ok(())
}
