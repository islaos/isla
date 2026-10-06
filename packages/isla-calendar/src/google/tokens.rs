//! Access tokens: a `TokenSource` (GOA in real mode, a stub in tests) and
//! an in-memory cache that reuses each token until 60 s before it expires.

use std::collections::HashMap;
use std::sync::Mutex;
use std::time::{Duration, Instant};

use crate::proto::Failure;

/// Seconds before expiry at which a cached token is no longer handed out.
const MARGIN: Duration = Duration::from_secs(60);

pub trait TokenSource: Send + Sync {
    /// `(access_token, expires_in seconds)` for a GOA account.
    fn access_token(&self, account: &str) -> Result<(String, i64), Failure>;
    /// Asks the provider to check (and refresh) the account's credentials.
    fn ensure_credentials(&self, account: &str) -> Result<(), Failure>;
}

pub struct Tokens {
    source: Box<dyn TokenSource>,
    cache: Mutex<HashMap<String, (String, Instant)>>,
}

impl Tokens {
    pub fn new(source: Box<dyn TokenSource>) -> Self {
        Tokens { source, cache: Mutex::new(HashMap::new()) }
    }

    pub fn get(&self, account: &str) -> Result<String, Failure> {
        self.get_at(account, Instant::now())
    }

    /// The cached token if it is good past `now + 60 s`, else a new one.
    pub fn get_at(&self, account: &str, now: Instant) -> Result<String, Failure> {
        if let Some((token, expires)) = self.lock().get(account)
            && now + MARGIN < *expires
        {
            return Ok(token.clone());
        }
        let (token, expires_in) = self.source.access_token(account)?;
        let expires = now + Duration::from_secs(expires_in.max(0) as u64);
        self.lock().insert(account.to_owned(), (token.clone(), expires));
        Ok(token)
    }

    /// After a 401: drops the cached token, lets the provider check the
    /// credentials, and gets a fresh token.
    pub fn renew(&self, account: &str) -> Result<String, Failure> {
        self.lock().remove(account);
        self.source.ensure_credentials(account)?;
        self.get(account)
    }

    fn lock(&self) -> std::sync::MutexGuard<'_, HashMap<String, (String, Instant)>> {
        self.cache.lock().unwrap_or_else(std::sync::PoisonError::into_inner)
    }
}
