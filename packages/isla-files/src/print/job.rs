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

#[cfg(test)]
mod tests;

mod queue;
pub(super) use queue::*;
