//! Makes one thumbnail: reuses a valid cached one, honours fail markers,
//! renders the file, then stores the PNG or a fail marker.

use std::os::unix::fs::MetadataExt;
use std::path::{Path, PathBuf};

use image::DynamicImage;

use super::cache::{is_valid, md5_hex, text_mtime, uri_for};
use super::render::render;
use super::write::{encode, write_atomic};
use super::{Failure, Size};

/// The thumbnail of `path` at `size` under `root` (the `thumbnails`
/// directory), reusing a valid one or making it. `None` when there is none.
pub(super) fn make(path: &Path, size: Size, root: &Path) -> Option<PathBuf> {
    let meta = std::fs::metadata(path).ok()?;
    if !meta.is_file() {
        return None;
    }
    let mtime = meta.mtime();
    let uri = uri_for(path);
    let hash = md5_hex(&uri);
    let target = root.join(size.dir()).join(format!("{hash}.png"));
    if is_valid(&target, mtime) {
        return Some(target);
    }
    let fail = root.join("fail").join("isla-files").join(format!("{hash}.png"));
    if text_mtime(&fail) == Some(mtime) {
        return None;
    }

    let name = path.file_name()?.to_string_lossy();
    let mime = crate::entry::mime_of(&name, false);
    let kind = crate::entry::kind_of(&name, &mime, false, false);
    let mut texts = vec![
        ("Thumb::URI", uri),
        ("Thumb::MTime", mtime.to_string()),
        ("Thumb::Size", meta.len().to_string()),
        ("Thumb::Mimetype", mime),
        ("Software", "isla-files".to_owned()),
    ];
    let made = render(path, kind, meta.len(), size.px(), &mut texts)?;
    store(path, made, &texts, target, &fail)
}

/// Writes the rendered thumbnail to `target`, or for a broken file a 1x1
/// marker to `fail`, logging why when there is no thumbnail.
fn store(
    path: &Path,
    made: Result<DynamicImage, Failure>,
    texts: &[(&str, String)],
    target: PathBuf,
    fail: &Path,
) -> Option<PathBuf> {
    match made {
        Ok(image) => match encode(&image, texts).and_then(|png| write_atomic(&target, &png)) {
            Ok(()) => Some(target),
            Err(error) => {
                eprintln!("isla-files: cannot write thumbnail of {}: {error:#}", path.display());
                None
            }
        },
        Err(Failure::Skip(why)) => {
            eprintln!("isla-files: no thumbnail for {}: {why}", path.display());
            None
        }
        Err(Failure::Broken(error)) => {
            eprintln!("isla-files: thumbnail of {} failed: {error:#}", path.display());
            let marker = DynamicImage::new_rgba8(1, 1);
            if let Err(error) = encode(&marker, texts).and_then(|png| write_atomic(fail, &png)) {
                eprintln!("isla-files: cannot write fail marker: {error:#}");
            }
            None
        }
    }
}
