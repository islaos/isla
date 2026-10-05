//! Print jobs: submitting a file (`print`) and watching it until it ends,
//! listing jobs (`printJobs`) and canceling one (`cancelPrint`).

use std::path::PathBuf;
use std::time::{Duration, Instant};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value as Json, json};

use super::cups::{call, job_uri, printer_path, printer_uri, request};
use super::document::document;
use super::ipp::{self, Attr, Message, Value};
use super::names::{job_state, quality_value, reasons};
use crate::proto::Req;

/// How long `print` keeps reporting a job that does not end.
const POLL_LIMIT: Duration = Duration::from_secs(600);

const JOB_ATTRS: &[&str] = &["job-id", "job-name", "job-state", "job-state-reasons", "job-printer-uri"];

pub(super) fn print(req: &Req) -> Result<Json> {
    let printer = req.str("printer")?;
    let path = PathBuf::from(req.str("path")?);
    let ranges = parse_pages(&req.str_or("pages", ""))?;
    let (data, format) = document(&path)?;

    let mut msg = request(ipp::PRINT_JOB, Some(&printer_uri(&printer)));
    let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    msg.op_attr(Attr::str("job-name", ipp::NAME, &name));
    msg.op_attr(Attr::str("document-format", ipp::MIME, format));
    job_options(req, &ranges, &mut msg)?;
    msg.data = data;

    let reply = call(&printer_path(&printer), &msg)?;
    let job = reply
        .group(ipp::JOB)
        .and_then(|g| g.int("job-id"))
        .ok_or_else(|| anyhow!("CUPS accepted the job without an id"))?;
    std::thread::spawn(move || watch(job));
    Ok(json!({ "job": job }))
}

/// The job attributes the request asks for: copies, page ranges, color,
/// sides, media, quality and hold.
fn job_options(req: &Req, ranges: &[(i32, i32)], msg: &mut Message) -> Result<()> {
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
    Ok(())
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

fn job_info(job: i32) -> Result<Json> {
    let mut msg = request(ipp::GET_JOB_ATTRIBUTES, None);
    msg.op_attr(Attr::str("job-uri", ipp::URI, &job_uri(job)));
    msg.op_attr(Attr::keywords("requested-attributes", JOB_ATTRS));
    let reply = call("/jobs/", &msg)?;
    let group = reply.group(ipp::JOB).ok_or_else(|| anyhow!("CUPS sent no job attributes"))?;
    Ok(job_json(group))
}

pub(super) fn list(req: &Req) -> Result<Json> {
    let printer = req.opt_str("printer").filter(|p| !p.is_empty());
    let jobs = jobs(printer.as_deref(), &req.str_or("which", "not-completed"))?;
    Ok(json!({ "jobs": jobs }))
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

pub(super) fn cancel(req: &Req) -> Result<Json> {
    let job = job_id(req)?;
    let mut msg = request(ipp::CANCEL_JOB, None);
    msg.op_attr(Attr::str("job-uri", ipp::URI, &job_uri(job)));
    call("/jobs/", &msg)?;
    Ok(json!({}))
}

fn job_id(req: &Req) -> Result<i32> {
    let job = req.u64("job", 0);
    if job == 0 || job > i32::MAX as u64 {
        bail!("missing job id");
    }
    Ok(job as i32)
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
}
