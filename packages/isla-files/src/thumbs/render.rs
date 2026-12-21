//! Picks a thumbnailer by file kind. Images, videos, audio and PDFs are all
//! decoded in the sandbox; this process only reads back the small PNG a
//! jailed run printed, under explicit limits, scaled to the requested bucket.

use std::io::Cursor;
use std::path::Path;

use anyhow::Context;
use image::{DynamicImage, ImageFormat, ImageReader, Limits, imageops::FilterType};

use super::Failure;
use super::image_job::from_image;
use super::tools::{Media, from_ffmpeg, from_pdf};

/// Images above this are not worth decoding for a thumbnail.
const MAX_IMAGE_BYTES: u64 = 200 * 1024 * 1024;
/// A tool's PNG: the tools already scale to the bucket, so a few pixels
/// over it and enough memory for that, no more.
const TOOL_MARGIN: u32 = 16;
const TOOL_ALLOC: u64 = 32 * 1024 * 1024;

pub(super) fn limits(side: u32, alloc: u64) -> Limits {
    let mut limits = Limits::default();
    limits.max_image_width = Some(side);
    limits.max_image_height = Some(side);
    limits.max_alloc = Some(alloc);
    limits
}

/// The PNG a sandboxed `tool` printed, refused when it is larger than the
/// `px` bucket it was asked for (plus `TOOL_MARGIN`).
pub(super) fn decode_tool_png(bytes: &[u8], px: u32, tool: &str) -> Result<DynamicImage, Failure> {
    let mut reader = ImageReader::with_format(Cursor::new(bytes), ImageFormat::Png);
    reader.limits(limits(px + TOOL_MARGIN, TOOL_ALLOC));
    let image = reader.decode().with_context(|| format!("{tool} output is not a PNG within {px} px"))?;
    Ok(image)
}

/// The thumbnail of `path` (of `kind`, `len` bytes) fitting `px`. Images
/// add their original dimensions to `texts`. `None` when no thumbnailer
/// handles the kind.
pub(super) fn render(
    path: &Path,
    kind: &str,
    len: u64,
    px: u32,
    texts: &mut Vec<(&'static str, String)>,
) -> Option<Result<DynamicImage, Failure>> {
    let made = match kind {
        "image" if len > MAX_IMAGE_BYTES => Err(Failure::Skip("image too large".into())),
        "image" => from_image(path, px).map(|(image, (w, h))| {
            texts.push(("Thumb::Image::Width", w.to_string()));
            texts.push(("Thumb::Image::Height", h.to_string()));
            image
        }),
        "video" => from_ffmpeg(path, px, Media::Video),
        "audio" => from_ffmpeg(path, px, Media::Audio),
        "pdf" => from_pdf(path, px),
        _ => return None,
    };
    Some(made)
}

/// Scales `image` to fit in `px` x `px`, keeping its aspect ratio. Small
/// images stay as they are (the spec asks not to upscale).
pub(super) fn fit(image: DynamicImage, px: u32) -> DynamicImage {
    if image.width() <= px && image.height() <= px {
        return image;
    }
    // Huge photos: a fast box reduction to twice the target first, then a
    // proper filter, which is both quick and sharp.
    let image = if image.width() > px * 4 || image.height() > px * 4 {
        image.thumbnail(px * 2, px * 2)
    } else {
        image
    };
    image.resize(px, px, FilterType::Triangle)
}
