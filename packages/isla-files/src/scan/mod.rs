//! Scanning over eSCL. PROTOCOL.md, "Scan".
//!
//! A session collects pages as JPEG files in
//! `$XDG_CACHE_HOME/isla/scan/<session>/`; `scanFinish` turns them into
//! one PDF or one image per page in the chosen folder. Previews are
//! sessions of their own that live until the next preview.

mod escl;
mod pdf;

use std::collections::HashMap;
use std::path::{Path, PathBuf};
use std::sync::{Arc, LazyLock, Mutex, Once};

use anyhow::{Context, Result, anyhow, bail};
use serde_json::{Value, json};

use crate::proto::{Handled, Req, event, next_id};

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "scanners" => req.spawn(|_| scanners()),
        "scannerCaps" => req.spawn(|req| {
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
        }),
        "scannerStatus" => req.spawn(|req| {
            let (state, adf) = escl::status(&root_url(req)?)?;
            Ok(json!({ "state": state, "adf": adf }))
        }),
        "scan" => {
            let result = scan(&req);
            req.finish(result);
        }
        "scanFinish" => req.spawn(finish),
        "scanDiscard" => {
            let result = session_id(&req).map(|id| {
                discard(id);
                json!({})
            });
            req.finish(result);
        }
        _ => return Err(req),
    }
    Ok(())
}

fn on_path(bin: &str) -> bool {
    std::env::var_os("PATH")
        .is_some_and(|path| std::env::split_paths(&path).any(|dir| dir.join(bin).is_file()))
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

fn root_url(req: &Req) -> Result<String> {
    let url = req.str("url")?;
    if !url.starts_with("http://") && !url.starts_with("https://") {
        bail!("not an eSCL URL: {url}");
    }
    Ok(url.trim_end_matches('/').to_owned())
}

struct Page {
    path: PathBuf,
    dpi: u32,
}

struct Session {
    dir: PathBuf,
    pages: Vec<Page>,
    preview: bool,
}

static SESSIONS: LazyLock<Mutex<HashMap<u64, Session>>> = LazyLock::new(Default::default);
/// One scan at a time per device: eSCL scanners take a single job.
static DEVICES: LazyLock<Mutex<HashMap<String, Arc<Mutex<()>>>>> = LazyLock::new(Default::default);

fn cache_root() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| crate::entry::home().join(".cache"))
        .join("isla/scan")
}

fn sessions() -> std::sync::MutexGuard<'static, HashMap<u64, Session>> {
    SESSIONS.lock().unwrap_or_else(|e| e.into_inner())
}

fn session_id(req: &Req) -> Result<u64> {
    match req.u64("session", 0) {
        0 => Err(anyhow!("missing scan session")),
        id => Ok(id),
    }
}

fn discard(id: u64) {
    if let Some(session) = sessions().remove(&id) {
        let _ = std::fs::remove_dir_all(&session.dir);
    }
}

/// Starts a scan on its own thread and answers with its session and job
/// at once; the page arrives as `scanJob` events.
fn scan(req: &Req) -> Result<Value> {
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

    // Sessions do not outlive the process; whatever an earlier run left
    // behind is garbage.
    static CLEAN: Once = Once::new();
    CLEAN.call_once(|| {
        let _ = std::fs::remove_dir_all(cache_root());
    });

    let session = {
        let mut map = sessions();
        let requested = req.u64("session", 0);
        if preview {
            // The previous preview's image stays readable until now.
            let old: Vec<u64> = map.iter().filter(|(_, s)| s.preview).map(|(id, _)| *id).collect();
            for id in old {
                if let Some(s) = map.remove(&id) {
                    let _ = std::fs::remove_dir_all(&s.dir);
                }
            }
        }
        if !preview && requested != 0 {
            match map.get(&requested) {
                Some(s) if !s.preview => requested,
                _ => bail!("unknown scan session {requested}"),
            }
        } else {
            let id = next_id();
            map.insert(id, Session { dir: cache_root().join(id.to_string()), pages: Vec::new(), preview });
            id
        }
    };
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
    let next_page = || sessions().get(&session).map(|s| s.pages.len() + 1).unwrap_or(1);
    scan_event(job, session, "scanning", next_page(), "", "");
    match scan_page(&url, preview, photo, resolution, &color)
        .and_then(|(jpeg, dpi)| store(session, jpeg, dpi))
    {
        Ok((page, path)) => scan_event(job, session, "done", page, &path.to_string_lossy(), ""),
        Err(error) => scan_event(job, session, "failed", next_page(), "", &format!("{error:#}")),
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

fn encode_jpeg(image: &image::DynamicImage) -> Result<Vec<u8>> {
    let mut buf = Vec::new();
    image::codecs::jpeg::JpegEncoder::new_with_quality(&mut buf, 90).encode_image(image)?;
    Ok(buf)
}

/// Writes the page into its session and returns its number and path.
fn store(session: u64, jpeg: Vec<u8>, dpi: u32) -> Result<(usize, PathBuf)> {
    let mut map = sessions();
    let s = map.get_mut(&session).ok_or_else(|| anyhow!("the scan session was discarded"))?;
    std::fs::create_dir_all(&s.dir).with_context(|| format!("creating {}", s.dir.display()))?;
    let page = s.pages.len() + 1;
    let path = s.dir.join(format!("{page}.jpg"));
    std::fs::write(&path, jpeg).with_context(|| format!("writing {}", path.display()))?;
    s.pages.push(Page { path: path.clone(), dpi });
    Ok((page, path))
}

fn finish(req: &Req) -> Result<Value> {
    let id = session_id(req)?;
    let dir = PathBuf::from(req.str("dir")?);
    // A name, never a path.
    let name = req.str_or("name", "Scan").replace('/', "-");
    let name = if name.trim().is_empty() { "Scan".to_owned() } else { name.trim().to_owned() };
    let format = req.str_or("format", "pdf");
    let pages: Vec<(PathBuf, u32)> = {
        let map = sessions();
        let s = map.get(&id).ok_or_else(|| anyhow!("unknown scan session {id}"))?;
        s.pages.iter().map(|p| (p.path.clone(), p.dpi)).collect()
    };
    if pages.is_empty() {
        bail!("nothing was scanned");
    }
    let paths = save(&pages, &dir, &name, &format)?;
    discard(id);
    Ok(json!({ "paths": paths }))
}

fn save(pages: &[(PathBuf, u32)], dir: &Path, name: &str, format: &str) -> Result<Vec<String>> {
    let read = |path: &Path| std::fs::read(path).with_context(|| format!("reading {}", path.display()));
    let mut out = Vec::new();
    match format {
        "pdf" => {
            let jpegs = pages.iter().map(|(p, dpi)| Ok((read(p)?, *dpi))).collect::<Result<Vec<_>>>()?;
            out.push(write_new(dir, name, "pdf", &pdf::write(&jpegs)?)?);
        }
        "jpeg" | "png" => {
            for (i, (path, _)) in pages.iter().enumerate() {
                // One page keeps the plain name; several are numbered.
                let stem = if pages.len() == 1 { name.to_owned() } else { format!("{name}-{}", i + 1) };
                let jpeg = read(path)?;
                let saved = if format == "jpeg" {
                    write_new(dir, &stem, "jpg", &jpeg)?
                } else {
                    let image = image::load_from_memory(&jpeg).context("decoding a scanned page")?;
                    let mut png = std::io::Cursor::new(Vec::new());
                    image.write_to(&mut png, image::ImageFormat::Png)?;
                    write_new(dir, &stem, "png", &png.into_inner())?
                };
                out.push(saved);
            }
        }
        _ => bail!("unknown scan format `{format}`"),
    }
    Ok(out)
}

/// Writes `<stem>.<ext>` in `dir`, or `<stem> (2).<ext>` and on when the
/// name is taken; never replaces a file.
fn write_new(dir: &Path, stem: &str, ext: &str, bytes: &[u8]) -> Result<String> {
    use std::io::Write;
    for n in 1..10000 {
        let file = if n == 1 { format!("{stem}.{ext}") } else { format!("{stem} ({n}).{ext}") };
        let path = dir.join(file);
        match std::fs::OpenOptions::new().write(true).create_new(true).open(&path) {
            Ok(mut f) => {
                if let Err(error) = f.write_all(bytes) {
                    let _ = std::fs::remove_file(&path);
                    return Err(error).with_context(|| format!("writing {}", path.display()));
                }
                return Ok(path.to_string_lossy().into_owned());
            }
            Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(e).with_context(|| format!("creating {}", path.display())),
        }
    }
    bail!("no free name for {stem}.{ext} in {}", dir.display())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn jpeg() -> Vec<u8> {
        encode_jpeg(&image::DynamicImage::ImageRgb8(image::RgbImage::from_pixel(8, 6, image::Rgb([1, 2, 3]))))
            .unwrap()
    }

    #[test]
    fn saves_without_overwriting() {
        let cache = tempfile::tempdir().unwrap();
        let out = tempfile::tempdir().unwrap();
        let a = cache.path().join("1.jpg");
        let b = cache.path().join("2.jpg");
        std::fs::write(&a, jpeg()).unwrap();
        std::fs::write(&b, jpeg()).unwrap();
        let pages = vec![(a.clone(), 300), (b, 300)];
        let first = save(&pages, out.path(), "Doc", "pdf").unwrap();
        let second = save(&pages, out.path(), "Doc", "pdf").unwrap();
        assert!(first[0].ends_with("/Doc.pdf"));
        assert!(second[0].ends_with("/Doc (2).pdf"));
        let jpgs = save(&pages, out.path(), "Doc", "jpeg").unwrap();
        assert!(jpgs[0].ends_with("/Doc-1.jpg") && jpgs[1].ends_with("/Doc-2.jpg"));
        let png = save(&pages[..1], out.path(), "Doc", "png").unwrap();
        assert!(png[0].ends_with("/Doc.png"));
        assert!(std::fs::read(&png[0]).unwrap().starts_with(b"\x89PNG"));
        assert!(save(&pages, out.path(), "Doc", "tiff").is_err());
    }
}
