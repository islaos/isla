//! Thumbnails through ffmpeg, ffprobe and pdftoppm, each run in the sandbox.
//!
//! The file goes in as an fd; ffmpeg is held to the fd protocol and to a
//! demuxer and decoder allowlist per use.

use std::ffi::OsString;
use std::path::Path;

use anyhow::anyhow;
use image::DynamicImage;

use super::Failure;
use super::render::{decode_tool_png, fit};
use super::sandbox::{Deadline, INPUT_FD_ARG, INPUT_PATH, Job};

/// What ffmpeg reads a file as. A format entry matches any of a demuxer's
/// names (`mov` is also mp4, m4a and AVIF's ISO-BMFF; `matroska` also webm);
/// codecs are decoder names. Nothing else is probed or decoded.
#[derive(Clone, Copy)]
pub(super) enum Media {
    /// A frame of a video.
    Video,
    /// The cover art of an audio file.
    Audio,
    /// An image the `image` crate cannot read (AVIF, HEIF, ICO, ...).
    Image,
}

impl Media {
    fn formats(self) -> &'static str {
        match self {
            Media::Video => "mov,matroska,avi,mpegts,mpeg,flv,asf,ogg",
            Media::Audio => "mp3,flac,mov,ogg,matroska,asf,wav,aiff",
            Media::Image => "mov,ico,jpegxl_pipe,qoi_pipe",
        }
    }

    fn codecs(self) -> &'static str {
        match self {
            Media::Video => {
                "h264,hevc,vp8,vp9,libvpx,libvpx-vp9,av1,libdav1d,mpeg4,mpeg2video,mpeg1video,msmpeg4v3,\
                 wmv3,vc1,theora,mjpeg,prores"
            }
            Media::Audio => "mjpeg,png,bmp,gif,webp",
            Media::Image => "av1,libdav1d,hevc,png,bmp,libjxl,qoi",
        }
    }

    /// ffmpeg's and ffprobe's input options: the fd, its protocol, the lists.
    fn input(self) -> [&'static str; 8] {
        let (formats, codecs) = (self.formats(), self.codecs());
        [
            "-protocol_whitelist",
            "fd",
            "-format_whitelist",
            formats,
            "-codec_whitelist",
            codecs,
            "-fd",
            INPUT_FD_ARG,
        ]
    }
}

fn args(list: &[&str]) -> Vec<OsString> {
    list.iter().map(OsString::from).collect()
}

/// A frame of a video (at 10% of its length, or 1 s when that is unknown),
/// or the first picture of anything else, scaled by ffmpeg. Its ffprobe
/// and ffmpeg runs share one time budget.
pub(super) fn from_ffmpeg(path: &Path, px: u32, media: Media) -> Result<DynamicImage, Failure> {
    let deadline = Deadline::per_file();
    let seek = matches!(media, Media::Video);
    let at = if seek { duration(path, &deadline).map(|d| d * 0.1).unwrap_or(1.0) } else { 0.0 };
    let frame = match ffmpeg_frame(path, px, at, media, &deadline)? {
        // Shorter than the guess: take the first frame instead.
        bytes if bytes.is_empty() && at > 0.0 => ffmpeg_frame(path, px, 0.0, media, &deadline)?,
        bytes => bytes,
    };
    if frame.is_empty() {
        return Err(Failure::Broken(anyhow!("ffmpeg produced no frame")));
    }
    Ok(fit(decode_tool_png(&frame, px, "ffmpeg")?, px))
}

fn ffmpeg_frame(
    path: &Path,
    px: u32,
    at: f64,
    media: Media,
    deadline: &Deadline,
) -> Result<Vec<u8>, Failure> {
    // `min(iw,px)` keeps small videos from being upscaled.
    let scale = format!("scale=w=min(iw\\,{px}):h=min(ih\\,{px}):force_original_aspect_ratio=decrease");
    let at = format!("{at:.3}");
    // Four decoder threads and one encoder thread: a single frame gains
    // nothing from more, and each costs memory under the jail's cap (a 4K
    // HEVC frame with ffmpeg's default of one per core ran out of it).
    let mut list = vec!["-nostdin", "-v", "error", "-threads", "4"];
    list.extend(media.input());
    list.extend(["-ss", &at, "-i", "fd:", "-an", "-sn", "-frames:v", "1", "-vf", &scale]);
    list.extend(["-threads", "1", "-f", "image2pipe", "-vcodec", "png", "-"]);
    Job { tool: "ffmpeg", args: args(&list), input: path, fonts: false, deadline }.run()
}

/// Length in seconds from ffprobe, if it can tell.
fn duration(path: &Path, deadline: &Deadline) -> Option<f64> {
    let mut list = vec!["-v", "error"];
    list.extend(Media::Video.input());
    list.extend(["-show_entries", "format=duration", "-of", "default=nw=1:nk=1", "fd:"]);
    let out = Job { tool: "ffprobe", args: args(&list), input: path, fonts: false, deadline }.run().ok()?;
    let seconds: f64 = String::from_utf8_lossy(&out).trim().parse().ok()?;
    (seconds.is_finite() && seconds > 0.0).then_some(seconds)
}

/// The first page of a PDF rendered by pdftoppm, its long side `px`, with
/// the system's fonts for the ones a PDF does not embed.
pub(super) fn from_pdf(path: &Path, px: u32) -> Result<DynamicImage, Failure> {
    let size = px.to_string();
    let list = ["-png", "-f", "1", "-l", "1", "-scale-to", &size, "-singlefile", INPUT_PATH];
    let deadline = Deadline::per_file();
    let out =
        Job { tool: "pdftoppm", args: args(&list), input: path, fonts: true, deadline: &deadline }.run()?;
    if out.is_empty() {
        return Err(Failure::Broken(anyhow!("pdftoppm produced no page")));
    }
    Ok(fit(decode_tool_png(&out, px, "pdftoppm")?, px))
}
