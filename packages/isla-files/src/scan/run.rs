//! Running a scan request in the background: one job per device at a time,
//! the page fetched over eSCL, normalized to JPEG and stored in its session,
//! with progress reported as `scanJob` events.

use std::collections::HashMap;
use std::sync::{Arc, LazyLock, Mutex};

use anyhow::{Context, Result, bail};
use serde_json::{Value, json};

use super::{escl, pdf, root_url, session};
use crate::proto::{Req, event, next_id};

/// One scan at a time per device: eSCL scanners take a single job.
static DEVICES: LazyLock<Mutex<HashMap<String, Arc<Mutex<()>>>>> = LazyLock::new(Default::default);

/// Starts a scan on its own thread and answers with its session and job
/// at once; the page arrives as `scanJob` events.
pub(super) fn scan(req: &Req) -> Result<Value> {
    let url = root_url(req)?;
    let preview = req.bool("preview", false);
    let (resolution, color) = if preview {
        (75, "color".to_owned())
    } else {
        (req.u64("resolution", 300).clamp(1, 4800) as u32, req.str_or("color", "color"))
    };
    if !matches!(color.as_str(), "color" | "gray" | "bw") {
        bail!("unknown color mode `{color}`");
    }
    let photo = req.str_or("intent", "document") == "photo";
    let session = session::open(req.u64("session", 0), preview)?;
    let job = next_id();
    std::thread::spawn(move || run_scan(url, session, job, preview, photo, resolution, color));
    Ok(json!({ "session": session, "job": job }))
}

fn scan_event(job: u64, session: u64, state: &str, page: usize, image: &str, error: &str) {
    event(
        "scanJob",
        json!({ "job": job, "session": session, "state": state, "page": page, "image": image, "error": error }),
    );
}

fn run_scan(url: String, session: u64, job: u64, preview: bool, photo: bool, resolution: u32, color: String) {
    let device = {
        let mut devices = DEVICES.lock().unwrap_or_else(|e| e.into_inner());
        devices.entry(url.clone()).or_default().clone()
    };
    let _busy = device.lock().unwrap_or_else(|e| e.into_inner());
    scan_event(job, session, "scanning", session::next_page(session), "", "");
    match scan_page(&url, preview, photo, resolution, &color)
        .and_then(|(jpeg, dpi)| session::store(session, jpeg, dpi))
    {
        Ok((page, path)) => scan_event(job, session, "done", page, &path.to_string_lossy(), ""),
        Err(error) => {
            scan_event(job, session, "failed", session::next_page(session), "", &format!("{error:#}"))
        }
    }
}

/// Scans one page at the closest resolution the device offers. Black and
/// white comes back as JPEG only on some devices, so it is scanned in gray
/// and thresholded here.
fn scan_page(url: &str, preview: bool, photo: bool, resolution: u32, color: &str) -> Result<(Vec<u8>, u32)> {
    let caps = escl::caps(url)?;
    let dpi = caps.resolutions.iter().copied().min_by_key(|r| r.abs_diff(resolution)).unwrap_or(resolution);
    let ask = if color == "bw" { "gray" } else { color };
    let settings = escl::Settings {
        version: &caps.version,
        preview,
        photo,
        color: ask,
        resolution: dpi,
        width: if caps.max_width > 0 { caps.max_width } else { 2550 },
        height: if caps.max_height > 0 { caps.max_height } else { 3508 },
    };
    let page = escl::scan(url, &settings)?;
    let jpeg = if color == "bw" {
        let mut gray = image::load_from_memory(&page).context("decoding the scanned page")?.to_luma8();
        for px in gray.pixels_mut() {
            px.0[0] = if px.0[0] < 128 { 0 } else { 255 };
        }
        encode_jpeg(&image::DynamicImage::ImageLuma8(gray))?
    } else if pdf::jpeg_info(&page).is_ok() {
        page
    } else {
        // Some devices ignore the format they were asked for.
        let image = image::load_from_memory(&page).context("the scanner sent an unreadable page")?;
        encode_jpeg(&image)?
    };
    Ok((jpeg, dpi))
}

pub(super) fn encode_jpeg(image: &image::DynamicImage) -> Result<Vec<u8>> {
    let mut buf = Vec::new();
    image::codecs::jpeg::JpegEncoder::new_with_quality(&mut buf, 90).encode_image(image)?;
    Ok(buf)
}
