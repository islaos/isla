//! Image thumbnails decoded in the sandbox.
//!
//! The `image` crate parses untrusted files, so it runs jailed like ffmpeg
//! and pdftoppm: `isla-files image-thumb PX` is this binary again, started
//! by the jail with the file on `INPUT_FD` and Landlock, seccomp and the
//! resource limits already applied. It decodes, honours the EXIF
//! orientation, scales to the bucket and prints a header and a PNG on
//! stdout; the core only reads that PNG back under its own limits and
//! re-encodes it into the cache.

use std::ffi::OsString;
use std::fs::File;
use std::io::{BufReader, Write};
use std::os::fd::FromRawFd;
use std::path::Path;

use anyhow::{Context, anyhow};
use image::{DynamicImage, ImageDecoder, ImageReader};

use super::Failure;
use super::render::{decode_tool_png, fit, limits};
use super::sandbox::{Deadline, INPUT_FD, Job, OWN_TOOL, own_args};
use super::tools::{Media, from_ffmpeg};
use super::write::encode;

/// An image file's decode: at most 16384 px a side and 256 MiB (an 8K by
/// 8K RGBA photo), half the `image` crate's default allocation.
const IMAGE_SIDE: u32 = 16384;
const IMAGE_ALLOC: u64 = 256 * 1024 * 1024;
/// What the helper prints first: this line, the original width and height
/// (u32, little endian), then the PNG.
const HEADER: &[u8] = b"ISLA-IMG\n";
/// Printed instead when the `image` crate does not know the format.
const UNSUPPORTED: &[u8] = b"ISLA-UNSUPPORTED\n";

/// The thumbnail of an image and its original dimensions, decoded in the
/// sandbox; formats the `image` crate cannot read go through ffmpeg.
pub(super) fn from_image(path: &Path, px: u32) -> Result<(DynamicImage, (u32, u32)), Failure> {
    let args = own_args(px);
    let deadline = Deadline::per_file();
    let out = Job { tool: OWN_TOOL, args, input: path, fonts: false, deadline: &deadline }.run()?;
    if out.starts_with(UNSUPPORTED) || (split(&out).is_none() && contains(&out, UNSUPPORTED)) {
        // AVIF, HEIF, SVG and friends: ffmpeg knows some of them.
        let image = from_ffmpeg(path, px, Media::Image)?;
        let dims = (image.width(), image.height());
        return Ok((image, dims));
    }
    let (dims, png) = split(&out).ok_or_else(|| anyhow!("the image decoder printed no thumbnail"))?;
    Ok((fit(decode_tool_png(png, px, "image decoder")?, px), dims))
}

fn contains(haystack: &[u8], needle: &[u8]) -> bool {
    haystack.windows(needle.len()).any(|w| w == needle)
}

/// The dimensions and PNG after the header, which must start the output.
/// Under test it is searched for instead: the test build's helper runs
/// under libtest, which prints a line of its own before it.
fn split(out: &[u8]) -> Option<((u32, u32), &[u8])> {
    #[cfg(test)]
    let at = out.windows(HEADER.len()).position(|w| w == HEADER)? + HEADER.len();
    #[cfg(not(test))]
    let at = out.starts_with(HEADER).then_some(HEADER.len())?;
    let dims = out.get(at..at + 8)?;
    let word = |b: &[u8]| u32::from_le_bytes([b[0], b[1], b[2], b[3]]);
    Some(((word(&dims[..4]), word(&dims[4..])), &out[at + 8..]))
}

/// `isla-files image-thumb PX`, inside the jail. Never returns.
pub fn helper_main(args: &[OsString]) -> ! {
    let px = args.first().and_then(|a| a.to_str()?.parse::<u32>().ok());
    let result = px.context("no thumbnail size").and_then(|px| decode(px).context("decoding"));
    let code = match result {
        Ok(output) => match std::io::stdout().write_all(&output).and_then(|()| std::io::stdout().flush()) {
            Ok(()) => 0,
            Err(error) => {
                eprintln!("image-thumb: cannot write: {error}");
                1
            }
        },
        Err(error) => {
            eprintln!("image-thumb: {error:#}");
            1
        }
    };
    std::process::exit(code)
}

/// The helper's whole stdout for the file on `INPUT_FD`.
fn decode(px: u32) -> anyhow::Result<Vec<u8>> {
    // SAFETY: the jail checked that INPUT_FD is open; nothing else owns it.
    let file = unsafe { File::from_raw_fd(INPUT_FD) };
    let mut reader = ImageReader::new(BufReader::new(file)).with_guessed_format()?;
    reader.limits(limits(IMAGE_SIDE, IMAGE_ALLOC));
    let decoded = (|| -> image::ImageResult<DynamicImage> {
        let mut decoder = reader.into_decoder()?;
        let orientation = decoder.orientation()?;
        let mut image = DynamicImage::from_decoder(decoder)?;
        image.apply_orientation(orientation);
        Ok(image)
    })();
    let image = match decoded {
        Ok(image) => image,
        Err(image::ImageError::Unsupported(_)) => return Ok(UNSUPPORTED.to_vec()),
        Err(error) => return Err(error.into()),
    };
    let (w, h) = (image.width(), image.height());
    let mut out = HEADER.to_vec();
    out.extend(w.to_le_bytes());
    out.extend(h.to_le_bytes());
    out.extend(encode(&fit(image, px), &[])?);
    Ok(out)
}
