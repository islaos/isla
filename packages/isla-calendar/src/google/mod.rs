//! Google Calendar API v3 client: bearer tokens from a `TokenSource`, one
//! retry after a 401 (`EnsureCredentials` first), backoff on rate limits,
//! and errors mapped to PROTOCOL.md codes.

pub mod body;
pub mod calls;
pub mod convert;
pub mod errors;
pub mod http;
mod people;
pub mod rrule;
pub mod tokens;

#[cfg(test)]
mod tests;

use std::sync::Arc;
use std::time::Duration;

use serde_json::Value;

use crate::proto::Failure;
use http::{HttpRequest, Transport};
use tokens::Tokens;

const BASE: &str = "https://www.googleapis.com/calendar/v3";
/// Rate limited calls are retried this many times, waiting 1, 2, 4 s.
const RETRIES: u32 = 3;

pub struct Api {
    pub transport: Arc<dyn Transport>,
    tokens: Tokens,
    backoff: Duration,
}

impl Api {
    pub fn new(transport: Arc<dyn Transport>, tokens: Tokens) -> Self {
        Api { transport, tokens, backoff: Duration::from_secs(1) }
    }

    #[cfg(test)]
    pub fn without_backoff(mut self) -> Self {
        self.backoff = Duration::ZERO;
        self
    }

    /// A valid access token for the account (cached).
    pub fn token(&self, account: &str) -> Result<String, Failure> {
        self.tokens.get(account)
    }

    /// One call: `path` is relative to the API root and carries its query.
    /// The answer's JSON (`Null` for an empty body, as `events.delete` has).
    pub fn call(
        &self,
        account: &str,
        method: &'static str,
        path: &str,
        body: Option<&Value>,
    ) -> Result<Value, Failure> {
        let mut request = HttpRequest {
            method,
            url: format!("{BASE}{path}"),
            headers: Vec::new(),
            body: body.map(Value::to_string),
        };
        let mut token = self.tokens.get(account)?;
        let mut renewed = false;
        let mut attempt = 0;
        loop {
            request.headers = vec![("Authorization", format!("Bearer {token}"))];
            let response = self.transport.send(&request).map_err(|error| Failure::new("offline", error.0))?;
            if (200..300).contains(&response.status) {
                return Ok(serde_json::from_str(&response.body).unwrap_or(Value::Null));
            }
            if response.status == 401 && !renewed {
                renewed = true;
                token = self.tokens.renew(account).map_err(reauth)?;
                continue;
            }
            let failure = errors::classify(response.status, &response.body);
            if failure.code == "rateLimit" && attempt < RETRIES {
                std::thread::sleep(self.backoff * 2u32.pow(attempt));
                attempt += 1;
                continue;
            }
            // Still too fast after the retries: a plain HTTP failure.
            return Err(match failure.code {
                "rateLimit" => Failure::new("http", failure.message),
                _ => failure,
            });
        }
    }
}

/// GOA could not renew the credentials: the account needs a new sign in,
/// unless D-Bus itself failed.
fn reauth(failure: Failure) -> Failure {
    match failure.code {
        "goa" | "offline" => failure,
        _ => Failure::new("reauth", failure.message),
    }
}
