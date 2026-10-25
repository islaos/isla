//! Picks a thumbnailer by file kind and decodes images in process with the
//! `image` crate, under explicit limits, scaled down to the requested bucket.

use std::io::Cursor;
use std::path::Path;

use anyhow::Context;
use image::{DynamicImage, ImageDecoder, ImageFormat, ImageReader, Limits, imageops::FilterType};

use super::Failure;
use super::tools::{Media, from_ffmpeg, from_pdf};

/// Images above this are not worth decoding for a thumbnail.
const MAX_IMAGE_BYTES: u64 = 200 * 1024 * 1024;
/// An image file's decode: at most 16384 px a side and 256 MiB (an 8K by
/// 8K RGBA photo), half the `image` crate's default allocation.
const IMAGE_SIDE: u32 = 16384;
const IMAGE_ALLOC: u64 = 256 * 1024 * 1024;
/// A tool's PNG: the tools already scale to the bucket, so a few pixels
/// over it and enough memory for that, no more.
const TOOL_MARGIN: u32 = 16;
const TOOL_ALLOC: u64 = 32 * 1024 * 1024;

fn limits(side: u32, alloc: u64) -> Limits {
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

/// Decodes an image with the `image` crate (honouring EXIF orientation)
/// and scales it down; formats it cannot read go through ffmpeg. Returns
/// the thumbnail and the original dimensions.
fn from_image(path: &Path, px: u32) -> Result<(DynamicImage, (u32, u32)), Failure> {
    let decoded = (|| -> image::ImageResult<DynamicImage> {
        let mut reader = ImageReader::open(path)?.with_guessed_format()?;
        reader.limits(limits(IMAGE_SIDE, IMAGE_ALLOC));
        let mut decoder = reader.into_decoder()?;
        let orientation = decoder.orientation()?;
        let mut image = DynamicImage::from_decoder(decoder)?;
        image.apply_orientation(orientation);
        Ok(image)
    })();
    let image = match decoded {
        Ok(image) => image,
        // AVIF, HEIF, SVG and friends: ffmpeg knows some of them.
        Err(image::ImageError::Unsupported(_)) => {
            let image = from_ffmpeg(path, px, Media::Image)?;
            let dims = (image.width(), image.height());
            return Ok((image, dims));
        }
        Err(error) => return Err(Failure::Broken(error.into())),
    };
    let dims = (image.width(), image.height());
    Ok((fit(image, px), dims))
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
