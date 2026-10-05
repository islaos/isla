//! One HTTP/1.1 exchange on a stream we open ourselves, for the two places
//! ureq cannot serve: the CUPS domain socket, and devices whose embedded
//! servers only understand capitalized header names (ureq sends them in
//! lowercase, which some scanners answer with 400).

use std::io::{Read, Write};
use std::net::{TcpStream, ToSocketAddrs};
use std::time::Duration;

use anyhow::{Context, Result, anyhow};

pub struct Response {
    pub status: u16,
    pub head: String,
    pub body: Vec<u8>,
}

impl Response {
    pub fn header(&self, name: &str) -> Option<&str> {
        self.head.lines().skip(1).find_map(|l| {
            let (k, v) = l.split_once(':')?;
            k.trim().eq_ignore_ascii_case(name).then(|| v.trim())
        })
    }

    pub fn reason(&self) -> &str {
        self.head.lines().next().unwrap_or("").splitn(3, ' ').nth(2).unwrap_or("")
    }
}

/// Sends `head` (request line and headers, ending in a blank line, with
/// `Connection: close`) and `body`, then reads the response. Reading stops
/// as soon as the response is complete: some embedded servers keep the
/// connection open despite `Connection: close`.
pub fn exchange(mut stream: impl Read + Write, head: &str, body: &[u8]) -> Result<Response> {
    // One write: some embedded servers only read the first segment.
    let mut request = Vec::with_capacity(head.len() + body.len());
    request.extend_from_slice(head.as_bytes());
    request.extend_from_slice(body);
    stream.write_all(&request)?;
    let mut raw = Vec::new();
    let mut buf = [0u8; 16 * 1024];
    loop {
        let n = stream.read(&mut buf).context("reading the reply")?;
        raw.extend_from_slice(&buf[..n]);
        if let Some(response) = try_parse(&raw, n == 0)? {
            return Ok(response);
        }
    }
}

/// POSTs `body` to an `http://host:port/path` URL over plain TCP.
pub fn post(url: &str, content_type: &str, body: &[u8], timeout: Duration) -> Result<Response> {
    let rest = url.strip_prefix("http://").ok_or_else(|| anyhow!("not an http URL: {url}"))?;
    let (authority, path) = rest.find('/').map(|i| (&rest[..i], &rest[i..])).unwrap_or((rest, "/"));
    let (host, port) = match authority.rsplit_once(':') {
        Some((h, p)) if !p.contains(']') => (h, p.parse().with_context(|| format!("bad port in {url}"))?),
        _ => (authority, 80),
    };
    let bare = host.trim_start_matches('[').trim_end_matches(']');
    let addrs: Vec<_> =
        (bare, port).to_socket_addrs().with_context(|| format!("resolving {host}"))?.collect();
    let stream = addrs
        .iter()
        .find_map(|a| TcpStream::connect_timeout(a, Duration::from_secs(5)).ok())
        .ok_or_else(|| anyhow!("cannot connect to {authority}"))?;
    stream.set_read_timeout(Some(timeout))?;
    stream.set_write_timeout(Some(timeout))?;
    let head = format!(
        "POST {path} HTTP/1.1\r\nHost: {authority}\r\nContent-Type: {content_type}\r\n\
         Content-Length: {}\r\nConnection: close\r\n\r\n",
        body.len()
    );
    exchange(stream, &head, body)
}

/// A complete response, skipping interim 1xx ones and undoing chunked
/// encoding.
#[cfg(test)]
fn parse(raw: &[u8]) -> Result<Response> {
    try_parse(raw, true)?.ok_or_else(|| anyhow!("HTTP reply truncated"))
}

/// The response in `raw`, or `None` while more bytes are needed. At `eof`
/// a body without a length runs to the end and anything short is an error.
fn try_parse(mut raw: &[u8], eof: bool) -> Result<Option<Response>> {
    loop {
        let Some(end) = raw.windows(4).position(|w| w == b"\r\n\r\n") else {
            return if eof { Err(anyhow!("malformed HTTP reply")) } else { Ok(None) };
        };
        let head = String::from_utf8_lossy(&raw[..end]).into_owned();
        let rest = &raw[end + 4..];
        let status: u16 = head
            .lines()
            .next()
            .and_then(|l| l.split_whitespace().nth(1))
            .and_then(|s| s.parse().ok())
            .ok_or_else(|| anyhow!("malformed HTTP status line"))?;
        if (100..200).contains(&status) {
            raw = rest;
            continue;
        }
        let mut response = Response { status, head, body: Vec::new() };
        let body = if response.header("transfer-encoding").is_some_and(|v| v.eq_ignore_ascii_case("chunked"))
        {
            dechunk(rest)?
        } else {
            match response.header("content-length").and_then(|v| v.parse::<usize>().ok()) {
                Some(n) => rest.get(..n).map(<[u8]>::to_vec),
                None if eof => Some(rest.to_vec()),
                None => None,
            }
        };
        return match body {
            Some(body) => {
                response.body = body;
                Ok(Some(response))
            }
            None if eof => Err(anyhow!("HTTP reply truncated")),
            None => Ok(None),
        };
    }
}

/// The decoded body, or `None` until the last chunk has arrived.
fn dechunk(mut raw: &[u8]) -> Result<Option<Vec<u8>>> {
    let mut out = Vec::new();
    loop {
        let Some(eol) = raw.windows(2).position(|w| w == b"\r\n") else { return Ok(None) };
        let size_text = String::from_utf8_lossy(&raw[..eol]);
        let size = usize::from_str_radix(size_text.split(';').next().unwrap_or("").trim(), 16)
            .map_err(|_| anyhow!("bad HTTP chunk size"))?;
        raw = &raw[eol + 2..];
        if size == 0 {
            return Ok(Some(out));
        }
        let Some(chunk) = raw.get(..size) else { return Ok(None) };
        out.extend_from_slice(chunk);
        raw = raw.get(size + 2..).unwrap_or(&[]);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn bodies() {
        let plain = b"HTTP/1.1 100 Continue\r\n\r\nHTTP/1.1 200 OK\r\nContent-Length: 3\r\n\r\nabcdef";
        assert_eq!(parse(plain).unwrap().body, b"abc");
        let chunked =
            b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n2\r\nde\r\n0\r\n\r\n";
        assert_eq!(parse(chunked).unwrap().body, b"abcde");
        let created =
            parse(b"HTTP/1.1 201 Created\r\nLocation: /eSCL/ScanJobs/j1\r\nContent-Length: 0\r\n\r\n")
                .unwrap();
        assert_eq!((created.status, created.header("location")), (201, Some("/eSCL/ScanJobs/j1")));
        let denied = parse(b"HTTP/1.1 401 Unauthorized\r\n\r\n").unwrap();
        assert_eq!((denied.status, denied.reason()), (401, "Unauthorized"));
        assert!(parse(b"garbage").is_err());
    }

    #[test]
    fn knows_when_a_reply_is_complete() {
        // A 201 with an empty body is complete before the server closes.
        let created = b"HTTP/1.1 201 Created\r\nLocation: /j1\r\nContent-Length: 0\r\n\r\n";
        assert!(try_parse(created, false).unwrap().is_some());
        assert!(try_parse(&created[..20], false).unwrap().is_none());
        let short = b"HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nab";
        assert!(try_parse(short, false).unwrap().is_none());
        assert!(try_parse(short, true).is_err());
        let chunks = b"HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n";
        assert!(try_parse(chunks, false).unwrap().is_none());
        // No length: the body runs until the server closes.
        let open = b"HTTP/1.1 200 OK\r\n\r\nxyz";
        assert!(try_parse(open, false).unwrap().is_none());
        assert_eq!(try_parse(open, true).unwrap().unwrap().body, b"xyz");
    }
}
