//! `send`'s transport: smtp.gmail.com:465 (implicit TLS) with XOAUTH2,
//! one retry with a renewed token, then `reauth`. Gmail files the copy in
//! Sent itself.

use std::time::Duration;

use lettre::transport::smtp::authentication::{Credentials, Mechanism};
use lettre::{SmtpTransport, Transport};

use crate::imap::tokens;
use crate::proto::Failure;

const HOST: &str = "smtp.gmail.com";

fn transport(email: &str, token: &str) -> Result<SmtpTransport, Failure> {
    Ok(SmtpTransport::relay(HOST)
        .map_err(|e| Failure::new("smtp", e))?
        .port(465)
        .credentials(Credentials::new(email.to_owned(), token.to_owned()))
        .authentication(vec![Mechanism::Xoauth2])
        .timeout(Some(Duration::from_secs(60)))
        .build())
}

enum Sent {
    Refused(String),
    Failed(Failure),
}

fn attempt(email: &str, token: &str, message: &lettre::Message) -> Result<(), Sent> {
    let transport = transport(email, token).map_err(Sent::Failed)?;
    match transport.send(message) {
        Ok(_) => Ok(()),
        // 535: the credentials were refused.
        Err(e) if e.status().is_some_and(|c| c.to_string() == "535") => Err(Sent::Refused(e.to_string())),
        Err(e) if e.is_permanent() || e.is_transient() => Err(Sent::Failed(Failure::new("smtp", e))),
        Err(e) => Err(Sent::Failed(Failure::new("offline", e))),
    }
}

pub fn send(account: &str, email: &str, message: &lettre::Message) -> Result<(), Failure> {
    let token = tokens().get(account)?;
    match attempt(email, &token, message) {
        Ok(()) => Ok(()),
        Err(Sent::Failed(failure)) => Err(failure),
        Err(Sent::Refused(_)) => {
            let token = tokens().renew(account)?;
            attempt(email, &token, message).map_err(|error| match error {
                Sent::Refused(reason) => Failure::new("reauth", format!("SMTP refused the token: {reason}")),
                Sent::Failed(failure) => failure,
            })
        }
    }
}
