//! Thumbnails through external helpers (ffmpeg, ffprobe, pdftoppm), run
//! with a timeout and an output cap.

use std::io::Read;
use std::path::Path;
use std::process::{Command, Stdio};
use std::time::{Duration, Instant};

use anyhow::{Context, anyhow};
use image::DynamicImage;

use super::Failure;
use super::render::fit;

/// ffmpeg and pdftoppm get this long before they are killed.
const TOOL_TIMEOUT: Duration = Duration::from_secs(15);
/// Cap on what a helper may print, far above any real thumbnail.
const MAX_TOOL_OUTPUT: u64 = 64 * 1024 * 1024;

/// A frame of a video (at 10% of its length, or 1 s when that is unknown),
/// or the cover art of an audio file, scaled by ffmpeg.
pub(super) fn from_ffmpeg(path: &Path, px: u32, seek: bool) -> Result<DynamicImage, Failure> {
    let at = if seek { duration(path).map(|d| d * 0.1).unwrap_or(1.0) } else { 0.0 };
    let frame = match ffmpeg_frame(path, px, at)? {
        // Shorter than the guess: take the first frame instead.
        bytes if bytes.is_empty() && at > 0.0 => ffmpeg_frame(path, px, 0.0)?,
        bytes => bytes,
    };
    if frame.is_empty() {
        return Err(Failure::Broken(anyhow!("ffmpeg produced no frame")));
    }
    let image = image::load_from_memory_with_format(&frame, image::ImageFormat::Png)
        .context("ffmpeg output is not a PNG")?;
    Ok(fit(image, px))
}

fn ffmpeg_frame(path: &Path, px: u32, at: f64) -> Result<Vec<u8>, Failure> {
    // `min(iw,px)` keeps small videos from being upscaled.
    let scale = format!("scale=w=min(iw\\,{px}):h=min(ih\\,{px}):force_original_aspect_ratio=decrease");
    let mut cmd = Command::new("ffmpeg");
    cmd.args(["-nostdin", "-v", "error", "-ss", &format!("{at:.3}"), "-i"]).arg(path).args([
        "-an",
        "-sn",
        "-frames:v",
        "1",
        "-vf",
        &scale,
        "-f",
        "image2pipe",
        "-vcodec",
        "png",
        "-",
    ]);
    run_tool(cmd)
}

/// Length in seconds from ffprobe, if it can tell.
fn duration(path: &Path) -> Option<f64> {
    let mut cmd = Command::new("ffprobe");
    cmd.args(["-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1"]).arg(path);
    let out = run_tool(cmd).ok()?;
    let seconds: f64 = String::from_utf8_lossy(&out).trim().parse().ok()?;
    (seconds.is_finite() && seconds > 0.0).then_some(seconds)
}

/// The first page of a PDF rendered by pdftoppm, its long side `px`.
pub(super) fn from_pdf(path: &Path, px: u32) -> Result<DynamicImage, Failure> {
    let mut cmd = Command::new("pdftoppm");
    cmd.args(["-png", "-f", "1", "-l", "1", "-scale-to", &px.to_string(), "-singlefile"]).arg(path);
    let out = run_tool(cmd)?;
    if out.is_empty() {
        return Err(Failure::Broken(anyhow!("pdftoppm produced no page")));
    }
    let image = image::load_from_memory_with_format(&out, image::ImageFormat::Png)
        .context("pdftoppm output is not a PNG")?;
    Ok(fit(image, px))
}

/// Runs a helper and returns its stdout. A helper that is not installed is
/// a `Skip` (installing it later must work); one that fails or runs past
/// `TOOL_TIMEOUT` is `Broken`.
fn run_tool(mut cmd: Command) -> Result<Vec<u8>, Failure> {
    let program = cmd.get_program().to_string_lossy().into_owned();
    cmd.stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::piped());
    let mut child = match cmd.spawn() {
        Ok(child) => child,
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => {
            return Err(Failure::Skip(format!("{program} is not installed")));
        }
        Err(error) => return Err(Failure::Skip(format!("cannot run {program}: {error}"))),
    };
    // Drain both pipes on their own threads so a chatty helper never
    // blocks on a full pipe while we wait for it.
    let drain = |pipe: Option<Box<dyn Read + Send>>, cap: u64| {
        std::thread::spawn(move || {
            let mut data = Vec::new();
            if let Some(pipe) = pipe {
                let _ = pipe.take(cap).read_to_end(&mut data);
            }
            data
        })
    };
    let stdout = drain(child.stdout.take().map(|p| Box::new(p) as Box<dyn Read + Send>), MAX_TOOL_OUTPUT);
    let stderr = drain(child.stderr.take().map(|p| Box::new(p) as Box<dyn Read + Send>), 64 * 1024);
    let start = Instant::now();
    let status = loop {
        match child.try_wait() {
            Ok(Some(status)) => break status,
            Ok(None) if start.elapsed() > TOOL_TIMEOUT => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(Failure::Broken(anyhow!("{program} timed out")));
            }
            Ok(None) => std::thread::sleep(Duration::from_millis(20)),
            Err(error) => return Err(Failure::Broken(anyhow!("waiting for {program}: {error}"))),
        }
    };
    let out = stdout.join().unwrap_or_default();
    let err = stderr.join().unwrap_or_default();
    if !status.success() {
        let err = String::from_utf8_lossy(&err);
        let first = err.lines().next().unwrap_or("").trim();
        return Err(Failure::Broken(anyhow!("{program} failed ({status}): {first}")));
    }
    Ok(out)
}
