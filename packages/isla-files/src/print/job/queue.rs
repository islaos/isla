// The job queue: watching a job, listing jobs and canceling one.

use super::*;

/// Polls the job every second and reports each change of state or
/// reasons until it ends (or after ten minutes).
pub(super) fn watch(job: i32) {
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

pub(super) fn job_info(job: i32) -> Result<Json> {
    let mut msg = request(ipp::GET_JOB_ATTRIBUTES, None);
    msg.op_attr(Attr::str("job-uri", ipp::URI, &job_uri(job)));
    msg.op_attr(Attr::keywords("requested-attributes", JOB_ATTRS));
    let reply = call("/jobs/", &msg)?;
    let group = reply.group(ipp::JOB).ok_or_else(|| anyhow!("CUPS sent no job attributes"))?;
    Ok(job_json(group))
}

pub(in super::super) fn list(req: &Req) -> Result<Json> {
    let printer = req.opt_str("printer").filter(|p| !p.is_empty());
    let jobs = jobs(printer.as_deref(), &req.str_or("which", "not-completed"))?;
    Ok(json!({ "jobs": jobs }))
}

pub(super) fn jobs(printer: Option<&str>, which: &str) -> Result<Vec<Json>> {
    // `ipp://localhost/` asks about every queue.
    let uri = printer.map(printer_uri).unwrap_or_else(|| "ipp://localhost/".into());
    let mut msg = request(ipp::GET_JOBS, Some(&uri));
    msg.op_attr(Attr::str("which-jobs", ipp::KEYWORD, which));
    msg.op_attr(Attr::keywords("requested-attributes", JOB_ATTRS));
    let path = printer.map(printer_path).unwrap_or_else(|| "/".into());
    let reply = call(&path, &msg)?;
    Ok(reply.groups(ipp::JOB).map(job_json).collect())
}

pub(super) fn job_json(group: &ipp::Group) -> Json {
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

pub(in super::super) fn cancel(req: &Req) -> Result<Json> {
    let job = job_id(req)?;
    let mut msg = request(ipp::CANCEL_JOB, None);
    msg.op_attr(Attr::str("job-uri", ipp::URI, &job_uri(job)));
    call("/jobs/", &msg)?;
    Ok(json!({}))
}

pub(super) fn job_id(req: &Req) -> Result<i32> {
    let job = req.u64("job", 0);
    if job == 0 || job > i32::MAX as u64 {
        bail!("missing job id");
    }
    Ok(job as i32)
}

/// "1-3,5" -> [(1, 3), (5, 5)]. Empty means every page.
pub(super) fn parse_pages(text: &str) -> Result<Vec<(i32, i32)>> {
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
