//! Transport to the local CUPS: IPP requests over its domain socket or
//! HTTP, and the URIs and paths that name printers and jobs.

use std::os::unix::net::UnixStream;
use std::path::Path;
use std::sync::atomic::{AtomicU32, Ordering};
use std::time::Duration;

use anyhow::{Context, Result, bail};
use percent_encoding::{AsciiSet, CONTROLS, utf8_percent_encode};

use super::http;
use super::ipp::Message;

const SOCKET: &str = "/run/cups/cups.sock";
const HTTP_DEFAULT: &str = "http://localhost:631";

/// Printer names may hold characters a URI path cannot.
const SEGMENT: &AsciiSet =
    &CONTROLS.add(b' ').add(b'"').add(b'#').add(b'%').add(b'/').add(b'?').add(b'<').add(b'>');

pub(super) fn printer_path(name: &str) -> String {
    format!("/printers/{}", utf8_percent_encode(name, SEGMENT))
}

pub(super) fn printer_uri(name: &str) -> String {
    format!("ipp://localhost{}", printer_path(name))
}

pub(super) fn job_uri(job: i32) -> String {
    format!("ipp://localhost/jobs/{job}")
}

pub(super) fn request(op: u16, printer_uri: Option<&str>) -> Message {
    static NEXT: AtomicU32 = AtomicU32::new(1);
    Message::request(op, NEXT.fetch_add(1, Ordering::Relaxed), printer_uri, &user_name())
}

/// `$USER`, else the passwd entry: CUPS matches it against the job owner.
fn user_name() -> String {
    if let Some(user) = std::env::var("USER").ok().filter(|u| !u.is_empty()) {
        return user;
    }
    // SAFETY: getpwuid returns a pointer to static storage or null; the
    // name is copied out before anything else can call it on this thread.
    unsafe {
        let pw = libc::getpwuid(libc::getuid());
        if !pw.is_null() && !(*pw).pw_name.is_null() {
            return std::ffi::CStr::from_ptr((*pw).pw_name).to_string_lossy().into_owned();
        }
    }
    "isla".into()
}

/// Sends `msg` to CUPS at `path` and returns the response, failing on an
/// IPP error status.
pub(super) fn call(path: &str, msg: &Message) -> Result<Message> {
    let body = msg.encode();
    let bytes = match std::env::var("ISLA_CUPS").ok().filter(|v| !v.is_empty()) {
        Some(base) => post_http(&base, path, body)?,
        None if Path::new(SOCKET).exists() => post_socket(path, &body)?,
        None => post_http(HTTP_DEFAULT, path, body)?,
    };
    let reply = Message::decode(&bytes).context("reading CUPS reply")?;
    if !reply.success() {
        bail!("{}", reply.status_message());
    }
    Ok(reply)
}

fn post_http(base: &str, path: &str, body: Vec<u8>) -> Result<Vec<u8>> {
    let url = format!("{}{path}", base.trim_end_matches('/'));
    let agent: ureq::Agent =
        ureq::Agent::config_builder().timeout_global(Some(Duration::from_secs(120))).build().into();
    let mut response = agent
        .post(&url)
        .header("Content-Type", "application/ipp")
        .send(&body[..])
        .with_context(|| format!("CUPS at {base}"))?;
    Ok(response.body_mut().with_config().limit(64 << 20).read_to_vec()?)
}

/// One HTTP/1.1 exchange on the CUPS socket. `PeerCred` lets cupsd check
/// the user against the socket's peer credentials, so owners can cancel
/// their jobs without a password.
fn post_socket(path: &str, body: &[u8]) -> Result<Vec<u8>> {
    let stream = UnixStream::connect(SOCKET).context("connecting to CUPS")?;
    stream.set_read_timeout(Some(Duration::from_secs(120)))?;
    stream.set_write_timeout(Some(Duration::from_secs(120)))?;
    let head = format!(
        "POST {path} HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/ipp\r\n\
         Content-Length: {}\r\nAuthorization: PeerCred {}\r\nConnection: close\r\n\r\n",
        body.len(),
        user_name()
    );
    let response = http::exchange(stream, &head, body).context("talking to CUPS")?;
    if response.status != 200 {
        bail!("CUPS answered HTTP {} {}", response.status, response.reason());
    }
    Ok(response.body)
}
