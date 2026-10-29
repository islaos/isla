//! Gmail over IMAP: a session signed in with XOAUTH2 (one retry with a
//! renewed token, then `reauth`), and the errors as protocol failures.

pub mod act;
pub mod boxes;
pub mod cmd;
pub mod folders;
pub mod list;
pub mod pool;
pub mod thread;
pub mod tls;

use std::collections::HashMap;
use std::sync::{LazyLock, Mutex};
use std::time::{Duration, Instant};

use crate::goa::GoaTokens;
use crate::goa::tokens::Tokens;
use crate::proto::Failure;

pub type Session = ::imap::Session<tls::Tls>;

const HOST: &str = "imap.gmail.com";
const PORT: u16 = 993;

static TOKENS: LazyLock<Tokens> = LazyLock::new(|| Tokens::new(Box::new(GoaTokens)));

pub fn tokens() -> &'static Tokens {
    &TOKENS
}

/// The SASL XOAUTH2 initial response, before base64.
pub fn xoauth2(email: &str, token: &str) -> String {
    format!("user={email}\x01auth=Bearer {token}\x01\x01")
}

struct XOAuth2(String);

impl ::imap::Authenticator for XOAuth2 {
    type Response = String;

    /// The token first; after a failure Gmail sends its reason as a
    /// challenge, which takes an empty answer before the `NO`.
    fn process(&self, challenge: &[u8]) -> String {
        if challenge.is_empty() { self.0.clone() } else { String::new() }
    }
}

enum Login {
    Refused(String),
    Failed(Failure),
}

/// Whether a NO to AUTHENTICATE refuses the credentials (Gmail:
/// `[AUTHENTICATIONFAILED] Invalid credentials`), not a passing trouble
/// (`[UNAVAILABLE]`, too many connections, a server busy).
fn refuses_credentials(information: &str) -> bool {
    let text = information.to_ascii_uppercase();
    text.contains("AUTHENTICATIONFAILED") || text.contains("INVALID CREDENTIALS")
}

type Backoff = HashMap<String, (Instant, Duration)>;

/// Accounts whose last sign in failed for a passing reason: no new try
/// before the instant, and the wait doubles each time (5 s to 2 min).
static BACKOFF: LazyLock<Mutex<Backoff>> = LazyLock::new(Mutex::default);

fn backoff() -> std::sync::MutexGuard<'static, Backoff> {
    BACKOFF.lock().unwrap_or_else(std::sync::PoisonError::into_inner)
}

/// A signed-in session for a GOA account.
pub fn open(account: &str, email: &str) -> Result<Session, Failure> {
    if let Some((until, _)) = backoff().get(account)
        && Instant::now() < *until
    {
        return Err(Failure::new("imap", "Gmail refused the last sign in; trying again shortly"));
    }
    let result = sign_in(account, email);
    match &result {
        Err(f) if f.code == "imap" => {
            let mut map = backoff();
            let wait = map
                .get(account)
                .map_or(Duration::from_secs(5), |(_, w)| (*w * 2).min(Duration::from_secs(120)));
            map.insert(account.to_owned(), (Instant::now() + wait, wait));
        }
        Ok(_) => {
            backoff().remove(account);
        }
        Err(_) => {}
    }
    result
}

fn sign_in(account: &str, email: &str) -> Result<Session, Failure> {
    let token = tokens().get(account)?;
    match login(email, &token) {
        Ok(session) => Ok(session),
        Err(Login::Failed(failure)) => Err(failure),
        Err(Login::Refused(_)) => {
            let token = tokens().renew(account)?;
            login(email, &token).map_err(|error| match error {
                Login::Refused(reason) => Failure::new("reauth", format!("IMAP refused the token: {reason}")),
                Login::Failed(failure) => failure,
            })
        }
    }
}

fn login(email: &str, token: &str) -> Result<Session, Login> {
    let stream = tls::connect(HOST, PORT).map_err(|e| Login::Failed(Failure::new("offline", e)))?;
    let mut client = ::imap::Client::new(stream);
    client.read_greeting().map_err(|e| Login::Failed(failure(e)))?;
    match client.authenticate("XOAUTH2", &XOAuth2(xoauth2(email, token))) {
        Ok(session) => Ok(session),
        Err((::imap::Error::No(no), _)) if refuses_credentials(&no.information) => {
            Err(Login::Refused(no.information))
        }
        // Anything else at sign in (a NO for load, a BYE) passes.
        Err((::imap::Error::No(no), _)) => Err(Login::Failed(Failure::new("imap", no.information))),
        Err((::imap::Error::Bye(bye), _)) => Err(Login::Failed(Failure::new("imap", bye.information))),
        Err((error, _)) => Err(Login::Failed(failure(error))),
    }
}

/// An IMAP error as a failure: a dropped connection is `offline`, the
/// rest `imap`.
pub fn failure(error: ::imap::Error) -> Failure {
    match error {
        ::imap::Error::Io(e) => Failure::new("offline", e),
        ::imap::Error::ConnectionLost => Failure::new("offline", "connection lost"),
        ::imap::Error::Bye(bye) => Failure::new("offline", format!("server closed: {}", bye.information)),
        other => Failure::new("imap", other),
    }
}

#[cfg(test)]
mod tests {
    #[test]
    fn xoauth2_has_the_sasl_layout() {
        assert_eq!(super::xoauth2("a@x.example", "tok"), "user=a@x.example\x01auth=Bearer tok\x01\x01");
    }

    #[test]
    fn only_refused_credentials_mean_reauth() {
        assert!(super::refuses_credentials("[AUTHENTICATIONFAILED] Invalid credentials (Failure)"));
        assert!(!super::refuses_credentials("[UNAVAILABLE] Temporary System Problem. Try again later"));
        assert!(!super::refuses_credentials("Too many simultaneous connections. (Failure)"));
    }
}
