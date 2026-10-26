//! Wallhaven's API key in the user's keyring (`service isla-wallhaven`):
//! looked up on every search, probed by `wallhavenKeyring`, stored and
//! cleared by `wallhavenKey`.

use crate::web::keyring::Keyring;

pub const KEYRING: Keyring = Keyring { service: "isla-wallhaven", label: "Isla: Wallhaven API key", valid };

/// ^[A-Za-z0-9]{8,128}$.
pub fn valid(key: &str) -> bool {
    (8..=128).contains(&key.len()) && key.bytes().all(|b| b.is_ascii_alphanumeric())
}
