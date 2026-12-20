//! Test doubles for the Google client: a scripted transport and a counting
//! token source, so no test touches the network or D-Bus.

mod api;
mod bodies;
mod convert;
mod convert_roles;
mod paging;

use std::collections::VecDeque;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex};

use super::Api;
use super::http::{HttpRequest, HttpResponse, Offline, Transport};
use super::tokens::{TokenSource, Tokens};
use crate::proto::Failure;

/// Answers each request with the next scripted response and keeps every
/// request it saw.
#[derive(Default)]
pub struct Script {
    pub answers: Mutex<VecDeque<Result<HttpResponse, String>>>,
    pub seen: Mutex<Vec<HttpRequest>>,
}

impl Script {
    pub fn new(answers: Vec<(u16, &str)>) -> Arc<Self> {
        let answers = answers.into_iter().map(|(status, body)| Ok(reply(status, body))).collect();
        Arc::new(Script { answers: Mutex::new(answers), seen: Mutex::default() })
    }

    pub fn seen(&self) -> Vec<HttpRequest> {
        self.seen.lock().unwrap().clone()
    }
}

pub fn reply(status: u16, body: &str) -> HttpResponse {
    HttpResponse { status, body: body.to_owned(), etag: String::new() }
}

impl Transport for Script {
    fn send(&self, req: &HttpRequest) -> Result<HttpResponse, Offline> {
        self.seen.lock().unwrap().push(req.clone());
        match self.answers.lock().unwrap().pop_front() {
            Some(Ok(response)) => Ok(response),
            Some(Err(error)) => Err(Offline(error)),
            None => Err(Offline("no scripted answer".into())),
        }
    }
}

/// Hands out "token-1", "token-2", ... valid `lifetime` seconds; counts
/// `EnsureCredentials` calls, which fail when `ensure_fails`.
#[derive(Clone)]
pub struct Counter {
    pub issued: Arc<AtomicUsize>,
    pub ensured: Arc<AtomicUsize>,
    pub lifetime: i64,
    pub ensure_fails: bool,
}

impl Counter {
    pub fn new(lifetime: i64) -> Self {
        Counter { issued: Arc::default(), ensured: Arc::default(), lifetime, ensure_fails: false }
    }
}

impl TokenSource for Counter {
    fn access_token(&self, _account: &str) -> Result<(String, i64), Failure> {
        let n = self.issued.fetch_add(1, Ordering::SeqCst) + 1;
        Ok((format!("token-{n}"), self.lifetime))
    }

    fn ensure_credentials(&self, _account: &str) -> Result<(), Failure> {
        self.ensured.fetch_add(1, Ordering::SeqCst);
        if self.ensure_fails { Err(Failure::new("reauth", "NotAuthorized")) } else { Ok(()) }
    }
}

pub fn api(script: &Arc<Script>, tokens: Counter) -> Api {
    Api::new(script.clone(), Tokens::new(Box::new(tokens))).without_backoff()
}
