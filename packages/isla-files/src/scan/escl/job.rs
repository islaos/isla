//! Running one eSCL scan job: creating it, locating it and fetching its
//! page.

use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow, bail};

use super::settings::{Settings, settings_xml};
use super::{agent, get};

/// Where a job lives, from the Location header (absolute, rooted or
/// relative to the eSCL root).
pub(super) fn job_url(root: &str, location: &str) -> String {
    let location = location.trim().trim_end_matches('/');
    if location.starts_with("http://") || location.starts_with("https://") {
        location.to_owned()
    } else if location.starts_with('/') {
        // Scheme and authority of the root.
        let authority_end = root.find("://").map(|i| i + 3).and_then(|s| root[s..].find('/').map(|e| s + e));
        format!("{}{location}", &root[..authority_end.unwrap_or(root.len())])
    } else {
        format!("{root}/{location}")
    }
}

/// Runs one platen scan and returns the page as JPEG bytes. The job is
/// created over hand-written HTTP: HP's server rejects ureq's lowercase
/// `content-length`/`content-type` with a 400 (GETs carry neither).
pub fn scan(url: &str, settings: &Settings) -> Result<Vec<u8>> {
    let xml = settings_xml(settings);
    let response = crate::print::http::post(
        &format!("{url}/ScanJobs"),
        "text/xml",
        xml.as_bytes(),
        Duration::from_secs(30),
    )
    .with_context(|| format!("contacting the scanner at {url}"))?;
    match response.status {
        201 => {}
        503 => bail!("the scanner is busy"),
        status => bail!("the scanner refused the scan (HTTP {status})"),
    }
    let location =
        response.header("location").ok_or_else(|| anyhow!("the scanner created a job without a location"))?;
    let job = job_url(url, location);
    let result = fetch_page(&job);
    if result.is_err() {
        // Leave the device free for the next try.
        let _ = agent().delete(&job).call();
    }
    result
}

/// One NextDocument: the device answers 503 while it warms up or is still
/// processing, so that is retried for a while. Platen jobs hold one page;
/// asking again would only get a 404.
fn fetch_page(job: &str) -> Result<Vec<u8>> {
    let started = Instant::now();
    loop {
        let (status, body) = get(&format!("{job}/NextDocument"))?;
        match status {
            200 if !body.is_empty() => return Ok(body),
            200 | 503 if started.elapsed() < Duration::from_secs(90) => {
                std::thread::sleep(Duration::from_secs(1))
            }
            503 => bail!("the scanner stayed busy"),
            404 => bail!("the scanner returned no page"),
            _ => bail!("the scanner failed (HTTP {status})"),
        }
    }
}
