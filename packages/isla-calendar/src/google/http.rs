//! HTTP for the Google API and the ICS feed: a `Transport` trait, so tests
//! never touch the network, and its ureq (rustls) implementation.

use std::time::Duration;

use percent_encoding::{AsciiSet, NON_ALPHANUMERIC, utf8_percent_encode};

/// Everything but the URL "unreserved" characters is escaped.
const ESCAPE: &AsciiSet = &NON_ALPHANUMERIC.remove(b'-').remove(b'.').remove(b'_').remove(b'~');

/// The largest body read (an ICS feed of years of events stays far below).
const BODY_LIMIT: u64 = 64 * 1024 * 1024;

#[derive(Clone, Debug, Default)]
pub struct HttpRequest {
    pub method: &'static str,
    pub url: String,
    pub headers: Vec<(&'static str, String)>,
    /// A JSON body (sent as `application/json`), if any.
    pub body: Option<String>,
}

#[derive(Clone, Debug, Default)]
pub struct HttpResponse {
    pub status: u16,
    pub body: String,
    pub etag: String,
}

/// The request got no HTTP answer at all (DNS, connect, TLS, timeout).
#[derive(Debug)]
pub struct Offline(pub String);

pub trait Transport: Send + Sync {
    fn send(&self, req: &HttpRequest) -> Result<HttpResponse, Offline>;
}

pub struct Ureq {
    agent: ureq::Agent,
}

impl Ureq {
    pub fn new() -> Self {
        let config = ureq::Agent::config_builder()
            .http_status_as_error(false)
            .timeout_connect(Some(Duration::from_secs(10)))
            .timeout_global(Some(Duration::from_secs(60)))
            .build();
        Ureq { agent: ureq::Agent::new_with_config(config) }
    }
}

impl Transport for Ureq {
    fn send(&self, req: &HttpRequest) -> Result<HttpResponse, Offline> {
        let result = match (req.method, &req.body) {
            ("GET", _) => with_headers(self.agent.get(&req.url), req).call(),
            ("DELETE", _) => with_headers(self.agent.delete(&req.url), req).call(),
            (method, body) => {
                let builder = match method {
                    "PATCH" => self.agent.patch(&req.url),
                    "PUT" => self.agent.put(&req.url),
                    _ => self.agent.post(&req.url),
                };
                with_headers(builder, req)
                    .header("Content-Type", "application/json")
                    .send(body.as_deref().unwrap_or("").as_bytes())
            }
        };
        let mut response = result.map_err(|error| Offline(error.to_string()))?;
        let status = response.status().as_u16();
        let etag = response
            .headers()
            .get("etag")
            .and_then(|value| value.to_str().ok())
            .unwrap_or_default()
            .to_owned();
        let body = response
            .body_mut()
            .with_config()
            .limit(BODY_LIMIT)
            .read_to_string()
            .map_err(|error| Offline(error.to_string()))?;
        Ok(HttpResponse { status, body, etag })
    }
}

fn with_headers<B>(mut builder: ureq::RequestBuilder<B>, req: &HttpRequest) -> ureq::RequestBuilder<B> {
    for (name, value) in &req.headers {
        builder = builder.header(*name, value);
    }
    builder
}

/// One percent-encoded path segment (calendar ids carry `@` and `#`).
pub fn segment(text: &str) -> String {
    utf8_percent_encode(text, ESCAPE).to_string()
}

/// `?a=1&b=2`, values percent-encoded; empty when there are no pairs.
pub fn query(pairs: &[(&str, String)]) -> String {
    let parts: Vec<String> = pairs.iter().map(|(key, value)| format!("{key}={}", segment(value))).collect();
    if parts.is_empty() { String::new() } else { format!("?{}", parts.join("&")) }
}
