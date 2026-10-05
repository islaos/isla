//! eSCL (AirScan): finding scanners with avahi-browse, reading their
//! capabilities and status, and running one scan job. This root holds the
//! shared HTTP agent and the capability and status requests.

mod avahi;
mod caps;
mod discover;
mod job;
mod settings;
#[cfg(test)]
mod tests;

use std::sync::LazyLock;
use std::time::Duration;

use anyhow::{Context, Result, bail};

pub use avahi::Scanner;
pub use caps::Caps;
pub use discover::discover;
pub use job::scan;
pub use settings::Settings;

static AGENT: LazyLock<ureq::Agent> = LazyLock::new(|| {
    ureq::Agent::config_builder()
        // Status codes are protocol here (201, 503, 404), not errors.
        .http_status_as_error(false)
        .timeout_connect(Some(Duration::from_secs(5)))
        // A 1200 dpi page takes minutes before the first byte.
        .timeout_global(Some(Duration::from_secs(600)))
        .build()
        .into()
});

fn agent() -> &'static ureq::Agent {
    &AGENT
}

const MAX_PAGE: u64 = 512 << 20;

fn get(url: &str) -> Result<(u16, Vec<u8>)> {
    let mut response = agent().get(url).call().with_context(|| format!("contacting the scanner at {url}"))?;
    let status = response.status().as_u16();
    let body = response.body_mut().with_config().limit(MAX_PAGE).read_to_vec()?;
    Ok((status, body))
}

fn get_ok(url: &str) -> Result<String> {
    let (status, body) = get(url)?;
    if status != 200 {
        bail!("scanner answered HTTP {status} for {url}");
    }
    Ok(String::from_utf8_lossy(&body).into_owned())
}

pub fn caps(url: &str) -> Result<Caps> {
    caps::parse_caps(&get_ok(&format!("{url}/ScannerCapabilities"))?)
}

/// `(state, adf state)` from ScannerStatus.
pub fn status(url: &str) -> Result<(String, String)> {
    let xml = get_ok(&format!("{url}/ScannerStatus"))?;
    Ok((caps::first_text(&xml, "State"), caps::first_text(&xml, "AdfState")))
}
