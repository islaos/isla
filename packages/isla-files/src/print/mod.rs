//! Printing over IPP to the local CUPS. PROTOCOL.md, "Print".
//!
//! CUPS is reached on its domain socket (`/run/cups/cups.sock`) when it
//! exists: only there can a job's owner prove who they are (`PeerCred`),
//! which the default policy wants for Cancel-Job. `ISLA_CUPS`
//! (`http://host:port`) forces HTTP, as does a missing socket, in which
//! case CUPS listens on `http://localhost:631`.

pub mod http;
mod ipp;

use std::os::unix::net::UnixStream;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU32, Ordering};
use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow, bail};
use percent_encoding::{AsciiSet, CONTROLS, utf8_percent_encode};
use serde_json::{Value as Json, json};

use crate::proto::{Handled, Req};
use ipp::{Attr, Message, Value};

const SOCKET: &str = "/run/cups/cups.sock";
const HTTP_DEFAULT: &str = "http://localhost:631";
/// How long `print` keeps reporting a job that does not end.
const POLL_LIMIT: Duration = Duration::from_secs(600);

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "printers" => req.spawn(|_| printers()),
        "printerOptions" => req.spawn(|req| printer_options(&req.str("printer")?)),
        "print" => req.spawn(print),
        "printJobs" => req.spawn(|req| {
            let printer = req.opt_str("printer").filter(|p| !p.is_empty());
            let jobs = jobs(printer.as_deref(), &req.str_or("which", "not-completed"))?;
            Ok(json!({ "jobs": jobs }))
        }),
        "cancelPrint" => req.spawn(|req| {
            let job = job_id(req)?;
            let mut msg = request(ipp::CANCEL_JOB, None);
            msg.op_attr(Attr::str("job-uri", ipp::URI, &job_uri(job)));
            call("/jobs/", &msg)?;
            Ok(json!({}))
        }),
        _ => return Err(req),
    }
    Ok(())
}

fn printers() -> Result<Json> {
    let mut msg = request(ipp::CUPS_GET_PRINTERS, None);
    msg.op_attr(Attr::keywords(
        "requested-attributes",
        &[
            "printer-name",
            "printer-info",
            "printer-make-and-model",
            "printer-state",
            "printer-state-reasons",
            "printer-is-accepting-jobs",
        ],
    ));
    let reply = call("/", &msg)?;
    let default = default_printer();
    let printers: Vec<Json> = reply
        .groups(ipp::PRINTER)
        .filter_map(|p| {
            let name = p.str("printer-name")?;
            Some(json!({
                "name": name,
                "info": p.str("printer-info").unwrap_or(name),
                "model": p.str("printer-make-and-model").unwrap_or(""),
                "state": printer_state(p.int("printer-state").unwrap_or(3)),
                "reasons": reasons(p.strs("printer-state-reasons")),
                "default": default.as_deref() == Some(name),
                "accepting": p.first("printer-is-accepting-jobs") != Some(&Value::Boolean(false)),
            }))
        })
        .collect();
    Ok(json!({ "printers": printers }))
}

/// The user's default destination the way `lp` finds it: `$LPDEST`,
/// `$PRINTER`, `~/.cups/lpoptions`, then the server default.
fn default_printer() -> Option<String> {
    for var in ["LPDEST", "PRINTER"] {
        if let Some(name) = std::env::var(var).ok().filter(|v| !v.is_empty()) {
            return Some(name);
        }
    }
    if let Ok(text) = std::fs::read_to_string(crate::entry::home().join(".cups/lpoptions")) {
        let name = text
            .lines()
            .find_map(|l| l.strip_prefix("Default ").and_then(|rest| rest.split_whitespace().next()));
        if let Some(name) = name {
            // `name/instance`: the instance shares the queue.
            return Some(name.split('/').next().unwrap_or(name).to_owned());
        }
    }
    let mut msg = request(ipp::CUPS_GET_DEFAULT, None);
    msg.op_attr(Attr::keywords("requested-attributes", &["printer-name"]));
    // No default is a not-found status, not a failure worth reporting.
    let reply = call("/", &msg).ok()?;
    reply.group(ipp::PRINTER)?.str("printer-name").map(str::to_owned)
}

fn printer_options(printer: &str) -> Result<Json> {
    let mut msg = request(ipp::GET_PRINTER_ATTRIBUTES, Some(&printer_uri(printer)));
    msg.op_attr(Attr::keywords(
        "requested-attributes",
        &[
            "copies-supported",
            "copies-default",
            "print-color-mode-supported",
            "print-color-mode-default",
            "sides-supported",
            "sides-default",
            "media-supported",
            "media-default",
            "print-quality-supported",
            "print-quality-default",
            "page-ranges-supported",
            "document-format-supported",
            "printer-state",
            "printer-state-reasons",
            "printer-is-accepting-jobs",
            "printer-make-and-model",
            "printer-info",
        ],
    ));
    let reply = call(&printer_path(printer), &msg)?;
    let p = reply.group(ipp::PRINTER).ok_or_else(|| anyhow!("CUPS sent no attributes for {printer}"))?;
    let copies = match p.first("copies-supported") {
        Some(Value::Range(lo, hi)) => [*lo, *hi],
        _ => [1, 1],
    };
    let qualities = |name: &str| -> Vec<&str> {
        p.get(name)
            .map(|a| a.values.iter().filter_map(Value::as_int).filter_map(quality_name).collect())
            .unwrap_or_default()
    };
    Ok(json!({
        "copies": copies,
        "colors": p.strs("print-color-mode-supported"),
        "sides": p.strs("sides-supported"),
        // custom_min_/custom_max_ are the bounds of custom sizes, not sizes.
        "media": p
            .strs("media-supported")
            .into_iter()
            .filter(|m| !m.starts_with("custom_min_") && !m.starts_with("custom_max_"))
            .collect::<Vec<_>>(),
        "mediaDefault": p.str("media-default").unwrap_or(""),
        "qualities": qualities("print-quality-supported"),
        "pageRanges": p.first("page-ranges-supported") == Some(&Value::Boolean(true)),
        "formats": p.strs("document-format-supported"),
        // Not in the table but cheap: lets the sheet preselect what CUPS
        // would use anyway.
        "copiesDefault": p.int("copies-default").unwrap_or(1),
        "colorDefault": p.str("print-color-mode-default").unwrap_or(""),
        "sidesDefault": p.str("sides-default").unwrap_or(""),
        "qualityDefault": qualities("print-quality-default").first().copied().unwrap_or(""),
        "state": printer_state(p.int("printer-state").unwrap_or(3)),
        "reasons": reasons(p.strs("printer-state-reasons")),
        "accepting": p.first("printer-is-accepting-jobs") != Some(&Value::Boolean(false)),
        "model": p.str("printer-make-and-model").unwrap_or(""),
        "info": p.str("printer-info").unwrap_or(printer),
    }))
}

fn print(req: &Req) -> Result<Json> {
    let printer = req.str("printer")?;
    let path = PathBuf::from(req.str("path")?);
    let ranges = parse_pages(&req.str_or("pages", ""))?;
    let (data, format) = document(&path)?;

    let mut msg = request(ipp::PRINT_JOB, Some(&printer_uri(&printer)));
    let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    msg.op_attr(Attr::str("job-name", ipp::NAME, &name));
    msg.op_attr(Attr::str("document-format", ipp::MIME, format));
    let copies = req.u64("copies", 1).clamp(1, 9999) as i32;
    msg.job_attr(Attr::int("copies", copies));
    if !ranges.is_empty() {
        msg.job_attr(Attr::new("page-ranges", ranges.iter().map(|&(a, b)| Value::Range(a, b)).collect()));
    }
    for (arg, attr) in [("color", "print-color-mode"), ("sides", "sides"), ("media", "media")] {
        if let Some(value) = req.opt_str(arg).filter(|v| !v.is_empty()) {
            msg.job_attr(Attr::str(attr, ipp::KEYWORD, &value));
        }
    }
    if let Some(quality) = req.opt_str("quality").filter(|v| !v.is_empty()) {
        let value = quality_value(&quality).ok_or_else(|| anyhow!("unknown print quality `{quality}`"))?;
        msg.job_attr(Attr::enumeration("print-quality", value));
    }
    if req.bool("hold", false) {
        msg.job_attr(Attr::str("job-hold-until", ipp::KEYWORD, "indefinite"));
    }
    msg.data = data;

    let reply = call(&printer_path(&printer), &msg)?;
    let job = reply
        .group(ipp::JOB)
        .and_then(|g| g.int("job-id"))
        .ok_or_else(|| anyhow!("CUPS accepted the job without an id"))?;
    std::thread::spawn(move || watch(job));
    Ok(json!({ "job": job }))
}

/// Polls the job every second and reports each change of state or
/// reasons until it ends (or after ten minutes).
fn watch(job: i32) {
    let started = Instant::now();
    let mut last: Option<Json> = None;
    while started.elapsed() < POLL_LIMIT {
        match job_info(job) {
            Ok(info) => {
                let state = info["state"].as_str().unwrap_or("").to_owned();
                if last.as_ref() != Some(&info) {
                    crate::proto::event("printJob", info.clone());
                    last = Some(info);
                }
                if matches!(state.as_str(), "canceled" | "aborted" | "completed") {
                    return;
                }
            }
            Err(error) => eprintln!("isla-files: print job {job}: {error:#}"),
        }
        std::thread::sleep(Duration::from_secs(1));
    }
}

const JOB_ATTRS: &[&str] = &["job-id", "job-name", "job-state", "job-state-reasons", "job-printer-uri"];

fn job_info(job: i32) -> Result<Json> {
    let mut msg = request(ipp::GET_JOB_ATTRIBUTES, None);
    msg.op_attr(Attr::str("job-uri", ipp::URI, &job_uri(job)));
    msg.op_attr(Attr::keywords("requested-attributes", JOB_ATTRS));
    let reply = call("/jobs/", &msg)?;
    let group = reply.group(ipp::JOB).ok_or_else(|| anyhow!("CUPS sent no job attributes"))?;
    Ok(job_json(group))
}

fn jobs(printer: Option<&str>, which: &str) -> Result<Vec<Json>> {
    // `ipp://localhost/` asks about every queue.
    let uri = printer.map(printer_uri).unwrap_or_else(|| "ipp://localhost/".into());
    let mut msg = request(ipp::GET_JOBS, Some(&uri));
    msg.op_attr(Attr::str("which-jobs", ipp::KEYWORD, which));
    msg.op_attr(Attr::keywords("requested-attributes", JOB_ATTRS));
    let path = printer.map(printer_path).unwrap_or_else(|| "/".into());
    let reply = call(&path, &msg)?;
    Ok(reply.groups(ipp::JOB).map(job_json).collect())
}

fn job_json(group: &ipp::Group) -> Json {
    let printer = group
        .str("job-printer-uri")
        .and_then(|uri| uri.rsplit('/').next())
        .map(|name| percent_encoding::percent_decode_str(name).decode_utf8_lossy().into_owned())
        .unwrap_or_default();
    json!({
        "job": group.int("job-id").unwrap_or(0),
        "name": group.str("job-name").unwrap_or(""),
        "state": job_state(group.int("job-state").unwrap_or(3)),
        "reasons": reasons(group.strs("job-state-reasons")),
        "printer": printer,
    })
}

fn job_id(req: &Req) -> Result<i32> {
    let job = req.u64("job", 0);
    if job == 0 || job > i32::MAX as u64 {
        bail!("missing job id");
    }
    Ok(job as i32)
}

fn printer_state(state: i32) -> &'static str {
    match state {
        4 => "processing",
        5 => "stopped",
        _ => "idle",
    }
}

fn job_state(state: i32) -> &'static str {
    match state {
        4 => "held",
        5 => "processing",
        6 => "stopped",
        7 => "canceled",
        8 => "aborted",
        9 => "completed",
        _ => "pending",
    }
}

/// `none` is IPP's way of saying the list is empty.
fn reasons(list: Vec<String>) -> Vec<String> {
    list.into_iter().filter(|r| r != "none").collect()
}

fn quality_name(value: i32) -> Option<&'static str> {
    match value {
        3 => Some("draft"),
        4 => Some("normal"),
        5 => Some("high"),
        _ => None,
    }
}

fn quality_value(name: &str) -> Option<i32> {
    (3..=5).find(|&v| quality_name(v) == Some(name))
}

/// "1-3,5" -> [(1, 3), (5, 5)]. Empty means every page.
fn parse_pages(text: &str) -> Result<Vec<(i32, i32)>> {
    let mut ranges = Vec::new();
    for part in text.split(',').map(str::trim).filter(|p| !p.is_empty()) {
        let (lo, hi) = part.split_once('-').unwrap_or((part, part));
        let number = |s: &str| -> Result<i32> {
            let n: i32 = s.trim().parse().map_err(|_| anyhow!("bad page range `{part}`"))?;
            if n < 1 {
                bail!("pages start at 1 (`{part}`)");
            }
            Ok(n)
        };
        let (lo, hi) = (number(lo)?, number(hi)?);
        if lo > hi {
            bail!("page range `{part}` runs backwards");
        }
        ranges.push((lo, hi));
    }
    // IPP wants ascending, non-overlapping ranges.
    ranges.sort_unstable();
    if ranges.windows(2).any(|w| w[1].0 <= w[0].1) {
        bail!("page ranges overlap");
    }
    Ok(ranges)
}

const OFFICE: &[&str] = &["odt", "docx", "ods", "xlsx", "odp", "pptx", "doc", "xls", "ppt", "rtf"];

/// The bytes CUPS gets and their format. PDF, JPEG, PNG and text go as
/// they are; images CUPS may not read become PNG; office documents become
/// PDF through LibreOffice.
fn document(path: &Path) -> Result<(Vec<u8>, &'static str)> {
    let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let ext = name.rsplit_once('.').map(|(_, e)| e.to_ascii_lowercase()).unwrap_or_default();
    let read = || std::fs::read(path).with_context(|| format!("reading {}", path.display()));
    match ext.as_str() {
        "pdf" => return Ok((read()?, "application/pdf")),
        "jpg" | "jpeg" => return Ok((read()?, "image/jpeg")),
        "png" => return Ok((read()?, "image/png")),
        "gif" | "webp" | "bmp" | "tif" | "tiff" => {
            let image = image::load_from_memory(&read()?).with_context(|| format!("decoding {name}"))?;
            let mut png = std::io::Cursor::new(Vec::new());
            image.write_to(&mut png, image::ImageFormat::Png).context("converting to PNG")?;
            return Ok((png.into_inner(), "image/png"));
        }
        e if OFFICE.contains(&e) => return Ok((office_to_pdf(path)?, "application/pdf")),
        _ => {}
    }
    let mime = crate::entry::mime_of(&name, false);
    if matches!(crate::entry::kind_of(&name, &mime, false, false), "text" | "code") {
        return Ok((read()?, "text/plain"));
    }
    bail!("cannot print {mime} files")
}

fn office_to_pdf(path: &Path) -> Result<Vec<u8>> {
    let soffice = ["soffice", "libreoffice"].iter().find_map(|bin| which(bin)).ok_or_else(|| {
        anyhow!("printing office documents needs LibreOffice (soffice), which is not installed")
    })?;
    let tmp = std::env::temp_dir().join(format!(
        "isla-files-print-{}-{}",
        std::process::id(),
        crate::proto::next_id()
    ));
    std::fs::create_dir_all(&tmp)?;
    let result = (|| {
        // A private profile: a running LibreOffice would otherwise take the
        // conversion over and return before the file exists.
        let profile = format!("-env:UserInstallation=file://{}", tmp.join("profile").display());
        let status = std::process::Command::new(soffice)
            .args([&profile, "--headless", "--convert-to", "pdf", "--outdir"])
            .arg(&tmp)
            .arg(path)
            .stdin(std::process::Stdio::null())
            .stdout(std::process::Stdio::null())
            .status()
            .context("running soffice")?;
        if !status.success() {
            bail!("soffice could not convert {}", path.display());
        }
        let stem = path.file_stem().unwrap_or_default();
        std::fs::read(tmp.join(stem).with_extension("pdf")).context("soffice produced no PDF")
    })();
    let _ = std::fs::remove_dir_all(&tmp);
    result
}

fn which(bin: &str) -> Option<PathBuf> {
    std::env::split_paths(&std::env::var_os("PATH")?).map(|d| d.join(bin)).find(|p| p.is_file())
}

// Transport.

/// Printer names may hold characters a URI path cannot.
const SEGMENT: &AsciiSet =
    &CONTROLS.add(b' ').add(b'"').add(b'#').add(b'%').add(b'/').add(b'?').add(b'<').add(b'>');

fn printer_path(name: &str) -> String {
    format!("/printers/{}", utf8_percent_encode(name, SEGMENT))
}

fn printer_uri(name: &str) -> String {
    format!("ipp://localhost{}", printer_path(name))
}

fn job_uri(job: i32) -> String {
    format!("ipp://localhost/jobs/{job}")
}

fn request(op: u16, printer_uri: Option<&str>) -> Message {
    static NEXT: AtomicU32 = AtomicU32::new(1);
    Message::request(op, NEXT.fetch_add(1, Ordering::Relaxed), printer_uri, &user_name())
}

/// `$USER`, else the passwd entry: CUPS matches it against the job owner.
fn user_name() -> String {
    if let Some(user) = std::env::var("USER").ok().filter(|u| !u.is_empty()) {
        return user;
    }
    // SAFETY: getpwuid returns a pointer to static storage or null; the
    // name is copied out before anything else can call it on this thread.
    unsafe {
        let pw = libc::getpwuid(libc::getuid());
        if !pw.is_null() && !(*pw).pw_name.is_null() {
            return std::ffi::CStr::from_ptr((*pw).pw_name).to_string_lossy().into_owned();
        }
    }
    "isla".into()
}

/// Sends `msg` to CUPS at `path` and returns the response, failing on an
/// IPP error status.
fn call(path: &str, msg: &Message) -> Result<Message> {
    let body = msg.encode();
    let bytes = match std::env::var("ISLA_CUPS").ok().filter(|v| !v.is_empty()) {
        Some(base) => post_http(&base, path, body)?,
        None if Path::new(SOCKET).exists() => post_socket(path, &body)?,
        None => post_http(HTTP_DEFAULT, path, body)?,
    };
    let reply = Message::decode(&bytes).context("reading CUPS reply")?;
    if !reply.success() {
        bail!("{}", reply.status_message());
    }
    Ok(reply)
}

fn post_http(base: &str, path: &str, body: Vec<u8>) -> Result<Vec<u8>> {
    let url = format!("{}{path}", base.trim_end_matches('/'));
    let agent: ureq::Agent =
        ureq::Agent::config_builder().timeout_global(Some(Duration::from_secs(120))).build().into();
    let mut response = agent
        .post(&url)
        .header("Content-Type", "application/ipp")
        .send(&body[..])
        .with_context(|| format!("CUPS at {base}"))?;
    Ok(response.body_mut().with_config().limit(64 << 20).read_to_vec()?)
}

/// One HTTP/1.1 exchange on the CUPS socket. `PeerCred` lets cupsd check
/// the user against the socket's peer credentials, so owners can cancel
/// their jobs without a password.
fn post_socket(path: &str, body: &[u8]) -> Result<Vec<u8>> {
    let stream = UnixStream::connect(SOCKET).context("connecting to CUPS")?;
    stream.set_read_timeout(Some(Duration::from_secs(120)))?;
    stream.set_write_timeout(Some(Duration::from_secs(120)))?;
    let head = format!(
        "POST {path} HTTP/1.1\r\nHost: localhost\r\nContent-Type: application/ipp\r\n\
         Content-Length: {}\r\nAuthorization: PeerCred {}\r\nConnection: close\r\n\r\n",
        body.len(),
        user_name()
    );
    let response = http::exchange(stream, &head, body).context("talking to CUPS")?;
    if response.status != 200 {
        bail!("CUPS answered HTTP {} {}", response.status, response.reason());
    }
    Ok(response.body)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn page_ranges() {
        assert_eq!(parse_pages("1-3,5").unwrap(), [(1, 3), (5, 5)]);
        assert_eq!(parse_pages(" 7 , 2-4 ").unwrap(), [(2, 4), (7, 7)]);
        assert!(parse_pages("").unwrap().is_empty());
        for bad in ["a", "0", "3-1", "1-", "-2", "1-3,2", "1..3"] {
            assert!(parse_pages(bad).is_err(), "{bad} should fail");
        }
    }

    #[test]
    fn qualities() {
        assert_eq!(quality_value("draft"), Some(3));
        assert_eq!(quality_value("high"), Some(5));
        assert_eq!(quality_value("best"), None);
        assert_eq!(quality_name(4), Some("normal"));
    }

    #[test]
    fn documents() {
        let dir = tempfile::tempdir().unwrap();
        let gif = dir.path().join("a.gif");
        image::RgbImage::new(2, 2).save(&gif).unwrap();
        let (png, format) = document(&gif).unwrap();
        assert_eq!(format, "image/png");
        assert!(png.starts_with(b"\x89PNG"));
        let text = dir.path().join("notes.md");
        std::fs::write(&text, "hi").unwrap();
        assert_eq!(document(&text).unwrap().1, "text/plain");
        let bin = dir.path().join("a.bin");
        std::fs::write(&bin, "x").unwrap();
        assert!(document(&bin).is_err());
    }
}
