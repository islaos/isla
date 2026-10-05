//! Scanning over eSCL. PROTOCOL.md, "Scan".
//!
//! A session collects pages as JPEG files in
//! `$XDG_CACHE_HOME/isla/scan/<session>/`; `scanFinish` turns them into
//! one PDF or one image per page in the chosen folder. Previews are
//! sessions of their own that live until the next preview. This root
//! dispatches the commands and answers the device queries.

mod escl;
mod pdf;
mod run;
mod save;
mod session;

use anyhow::{Result, bail};
use serde_json::{Value, json};

use crate::proto::{Handled, Req};

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "scanners" => req.spawn(|_| scanners()),
        "scannerCaps" => req.spawn(scanner_caps),
        "scannerStatus" => req.spawn(|req| {
            let (state, adf) = escl::status(&root_url(req)?)?;
            Ok(json!({ "state": state, "adf": adf }))
        }),
        "scan" => {
            let result = run::scan(&req);
            req.finish(result);
        }
        "scanFinish" => req.spawn(save::finish),
        "scanDiscard" => {
            let result = session::session_id(&req).map(|id| {
                session::discard(id);
                json!({})
            });
            req.finish(result);
        }
        _ => return Err(req),
    }
    Ok(())
}

fn scanners() -> Result<Value> {
    let mut list = escl::discover()?;
    // A scanner mDNS cannot see (another subnet, a VPN).
    if let Some(url) = std::env::var("ISLA_SCANNER_URL").ok().filter(|u| !u.is_empty()) {
        let url = url.trim_end_matches('/').to_owned();
        if !list.iter().any(|s| s.url == url) {
            list.push(escl::Scanner { name: url.clone(), url, model: String::new() });
        }
    }
    let scanners: Vec<Value> =
        list.into_iter().map(|s| json!({ "name": s.name, "url": s.url, "model": s.model })).collect();
    Ok(json!({ "scanners": scanners }))
}

fn scanner_caps(req: &Req) -> Result<Value> {
    let caps = escl::caps(&root_url(req)?)?;
    Ok(json!({
        "model": caps.model,
        "sources": caps.sources,
        "colors": caps.colors,
        "resolutions": caps.resolutions,
        "formats": caps.formats,
        "maxWidth": caps.max_width,
        "maxHeight": caps.max_height,
    }))
}

fn root_url(req: &Req) -> Result<String> {
    let url = req.str("url")?;
    if !url.starts_with("http://") && !url.starts_with("https://") {
        bail!("not an eSCL URL: {url}");
    }
    Ok(url.trim_end_matches('/').to_owned())
}
