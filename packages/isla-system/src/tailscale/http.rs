//! A minimal HTTP/1.0 client for tailscaled's LocalAPI on its Unix socket:
//! one request per connection, the body until the server closes.

use std::fmt;
use std::io::{BufRead, BufReader, Read, Write};
use std::os::unix::net::UnixStream;
use std::time::Duration;

/// Socket timeouts of a request (the watch stream's read has none).
const TIMEOUT: Duration = Duration::from_secs(5);
/// A status or prefs body larger than this is no LocalAPI answer.
const MAX_BODY: u64 = 16 << 20;
/// A status line or header longer than this ends the response.
const MAX_HEAD_LINE: usize = 8 << 10;

pub enum Error {
    /// No daemon on the socket.
    Connect(std::io::Error),
    Io(std::io::Error),
    /// Not an HTTP response.
    Malformed,
    /// An answer other than the one expected.
    Status(u16),
}

impl fmt::Display for Error {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Error::Connect(error) => write!(f, "connecting to tailscaled: {error}"),
            Error::Io(error) => write!(f, "talking to tailscaled: {error}"),
            Error::Malformed => f.write_str("tailscaled sent no HTTP response"),
            Error::Status(code) => write!(f, "tailscaled answered HTTP {code}"),
        }
    }
}

impl From<std::io::Error> for Error {
    fn from(error: std::io::Error) -> Error {
        Error::Io(error)
    }
}

pub struct Response {
    pub status: u16,
    pub body: Vec<u8>,
}

impl Response {
    /// The body's first line, for an error's message.
    pub fn first_line(&self) -> String {
        let text = String::from_utf8_lossy(&self.body);
        text.lines().next().unwrap_or("").trim().chars().take(200).collect()
    }
}

/// One request with 5 s timeouts; the body is read until the server closes.
pub fn request(socket: &str, method: &str, path: &str, body: Option<&str>) -> Result<Response, Error> {
    let stream = UnixStream::connect(socket).map_err(Error::Connect)?;
    stream.set_read_timeout(Some(TIMEOUT))?;
    stream.set_write_timeout(Some(TIMEOUT))?;
    let mut reader = BufReader::new(stream);
    send(reader.get_mut(), method, path, body)?;
    let status = head(&mut reader)?;
    let mut body = Vec::new();
    reader.take(MAX_BODY).read_to_end(&mut body)?;
    Ok(Response { status, body })
}

/// Connects for a stream: the caller sends with `send` and reads the head
/// with `head`, then the body line by line, with no read timeout.
pub fn connect(socket: &str) -> Result<UnixStream, Error> {
    let stream = UnixStream::connect(socket).map_err(Error::Connect)?;
    stream.set_write_timeout(Some(TIMEOUT))?;
    Ok(stream)
}

/// Writes the request: HTTP/1.0, so the server never chunks and closes
/// after the body.
pub fn send(stream: &mut UnixStream, method: &str, path: &str, body: Option<&str>) -> Result<(), Error> {
    let mut out = format!("{method} {path} HTTP/1.0\r\nHost: local-tailscaled.sock\r\nConnection: close\r\n");
    if let Some(body) = body {
        out.push_str(&format!("Content-Type: application/json\r\nContent-Length: {}\r\n", body.len()));
    }
    out.push_str("\r\n");
    out.push_str(body.unwrap_or(""));
    stream.write_all(out.as_bytes())?;
    Ok(())
}

/// Reads the status line and the headers; returns the status code.
pub fn head<R: BufRead>(reader: &mut R) -> Result<u16, Error> {
    let line = head_line(reader)?;
    let mut parts = line.split_ascii_whitespace();
    let status = match (parts.next(), parts.next()) {
        (Some(version), Some(code)) if version.starts_with("HTTP/") => code.parse().ok(),
        _ => None,
    };
    let status = status.ok_or(Error::Malformed)?;
    while !head_line(reader)?.is_empty() {}
    Ok(status)
}

/// One line of the head, without its CRLF.
fn head_line<R: BufRead>(reader: &mut R) -> Result<String, Error> {
    let mut line = Vec::new();
    Read::take(&mut *reader, MAX_HEAD_LINE as u64).read_until(b'\n', &mut line)?;
    if line.last() != Some(&b'\n') {
        return Err(Error::Malformed);
    }
    Ok(String::from_utf8_lossy(&line).trim_end_matches(['\r', '\n']).to_string())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_the_status_and_skips_the_headers() {
        let mut input: &[u8] = b"HTTP/1.0 403 Forbidden\r\nContent-Type: text/plain\r\n\r\naccess denied\n";
        assert_eq!(head(&mut input).ok(), Some(403));
        assert_eq!(input, b"access denied\n");
    }

    #[test]
    fn refuses_what_is_not_http() {
        let mut input: &[u8] = b"SSH-2.0-OpenSSH\r\n\r\n";
        assert!(head(&mut input).is_err());
        let mut cut: &[u8] = b"HTTP/1.0 200 OK\r\nContent-";
        assert!(head(&mut cut).is_err());
    }
}
