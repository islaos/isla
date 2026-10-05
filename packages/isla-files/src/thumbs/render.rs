//! Picks a thumbnailer by file kind and decodes images in process with the
//! `image` crate, scaled down to the requested bucket.

use std::path::Path;

use image::{DynamicImage, ImageDecoder, ImageReader, imageops::FilterType};

use super::Failure;
use super::tools::{from_ffmpeg, from_pdf};

/// Images above this are not worth decoding for a thumbnail.
const MAX_IMAGE_BYTES: u64 = 200 * 1024 * 1024;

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
        "video" => from_ffmpeg(path, px, true),
        "audio" => from_ffmpeg(path, px, false),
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
        let mut decoder = ImageReader::open(path)?.with_guessed_format()?.into_decoder()?;
        let orientation = decoder.orientation()?;
        let mut image = DynamicImage::from_decoder(decoder)?;
        image.apply_orientation(orientation);
        Ok(image)
    })();
    let image = match decoded {
        Ok(image) => image,
        // AVIF, HEIF, SVG and friends: ffmpeg knows some of them.
        Err(image::ImageError::Unsupported(_)) => {
            let image = from_ffmpeg(path, px, false)?;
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
