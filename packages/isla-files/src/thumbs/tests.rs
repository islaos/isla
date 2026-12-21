//! Tests for thumbnail naming, generation, validation and fail markers.

use std::os::unix::fs::{MetadataExt, PermissionsExt};
use std::path::Path;

use super::Size;
use super::cache::{is_valid, md5_hex, text_mtime, text_of, thumb_path, thumb_path_in, uri_for};
use super::generate::make;
use super::write::encode;

#[test]
fn uri_escaping_matches_glib() {
    assert_eq!(uri_for(Path::new("/home/u/a b#c%.png")), "file:///home/u/a%20b%23c%25.png");
    assert_eq!(uri_for(Path::new("/tmp/(x)+y=z@~.jpg")), "file:///tmp/(x)+y=z@~.jpg");
    assert_eq!(uri_for(Path::new("/tmp/ç.jpg")), "file:///tmp/%C3%A7.jpg");
}

#[test]
fn thumb_name_is_md5_of_uri() {
    // md5("file:///home/jens/photos/me.png"), the spec's own example.
    let path = thumb_path(Path::new("/home/jens/photos/me.png"), "normal");
    assert!(path.ends_with("normal/c6ee772d9e49320e97ec29a7eb5b1697.png"), "{path:?}");
}

fn gradient(w: u32, h: u32) -> image::RgbImage {
    image::RgbImage::from_fn(w, h, |x, y| image::Rgb([(x % 256) as u8, (y % 256) as u8, 128]))
}

/// Checks a written thumbnail against the spec and returns its size.
fn check_thumb(thumb: &Path, source: &Path) -> (u32, u32) {
    let meta = std::fs::metadata(source).unwrap();
    assert_eq!(text_of(thumb, "Thumb::URI").unwrap(), uri_for(source));
    assert_eq!(text_mtime(thumb), Some(meta.mtime()));
    assert_eq!(text_of(thumb, "Thumb::Size").unwrap(), meta.len().to_string());
    assert_eq!(text_of(thumb, "Software").unwrap(), "isla-files");
    let mode = std::fs::metadata(thumb).unwrap().permissions().mode() & 0o777;
    assert_eq!(mode, 0o600);
    let dir_mode = std::fs::metadata(thumb.parent().unwrap()).unwrap().permissions().mode() & 0o777;
    assert_eq!(dir_mode, 0o700);
    let image = image::open(thumb).unwrap();
    (image.width(), image.height())
}

#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn png_and_jpeg_thumbnails() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let png = dir.path().join("wide image.png");
    gradient(1000, 500).save(&png).unwrap();
    let jpeg = dir.path().join("tall.jpg");
    gradient(300, 900).save(&jpeg).unwrap();

    let thumb = make(&png, Size::Large, &root).unwrap();
    assert_eq!(thumb, thumb_path_in(&root, &png, "large"));
    assert_eq!(check_thumb(&thumb, &png), (256, 128));

    let thumb = make(&jpeg, Size::Large, &root).unwrap();
    let (w, h) = check_thumb(&thumb, &jpeg);
    assert_eq!(h, 256);
    assert!((84..=86).contains(&w), "{w}");
    assert_eq!(text_of(&thumb, "Thumb::Image::Height").unwrap(), "900");

    // Valid now: asking again reuses the file untouched.
    let before = std::fs::metadata(&thumb).unwrap().modified().unwrap();
    assert_eq!(make(&jpeg, Size::Large, &root).unwrap(), thumb);
    assert_eq!(std::fs::metadata(&thumb).unwrap().modified().unwrap(), before);
}

#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn small_images_are_not_upscaled() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let png = dir.path().join("icon.png");
    gradient(40, 30).save(&png).unwrap();
    let thumb = make(&png, Size::XLarge, &root).unwrap();
    assert!(thumb.starts_with(root.join("x-large")));
    assert_eq!(check_thumb(&thumb, &png), (40, 30));
}

#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn stale_thumbnail_is_remade() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let png = dir.path().join("a.png");
    gradient(300, 300).save(&png).unwrap();
    let thumb = make(&png, Size::Large, &root).unwrap();
    // Pretend the source changed: a different stored mtime.
    let image = image::open(&thumb).unwrap();
    let texts = [("Thumb::URI", uri_for(&png)), ("Thumb::MTime", "1".to_owned())];
    std::fs::write(&thumb, encode(&image, &texts).unwrap()).unwrap();
    assert!(!is_valid(&thumb, std::fs::metadata(&png).unwrap().mtime()));
    make(&png, Size::Large, &root).unwrap();
    check_thumb(&thumb, &png);
}

#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn corrupt_image_gets_a_fail_marker() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let bad = dir.path().join("broken.png");
    std::fs::write(&bad, b"\x89PNG\r\n\x1a\nnot really a png").unwrap();
    assert_eq!(make(&bad, Size::Large, &root), None);
    let marker = root.join("fail/isla-files").join(format!("{}.png", md5_hex(&uri_for(&bad))));
    check_thumb(&marker, &bad);
    assert!(!thumb_path_in(&root, &bad, "large").exists());
    // The marker short-circuits the next attempt.
    assert_eq!(make(&bad, Size::Large, &root), None);
}

#[test]
fn no_thumbnailer_no_marker() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let text = dir.path().join("notes.txt");
    std::fs::write(&text, "hi").unwrap();
    assert_eq!(make(&text, Size::Large, &root), None);
    assert!(!root.exists());
}

mod images;
mod media;
