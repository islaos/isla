// Tests of image thumbnails, decoded by the jailed helper.

use super::*;

#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn every_format_thumbnails_in_the_sandbox() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    for name in ["a.png", "a.jpg", "a.webp", "a.gif", "a.bmp"] {
        let path = dir.path().join(name);
        let wide = image::DynamicImage::ImageRgb8(gradient(800, 400));
        wide.save(&path).unwrap_or_else(|e| panic!("{name}: {e}"));
        let thumb = make(&path, Size::Large, &root).unwrap_or_else(|| panic!("no thumbnail for {name}"));
        assert_eq!(check_thumb(&thumb, &path), (256, 128), "{name}");
        assert_eq!(text_of(&thumb, "Thumb::Image::Width").unwrap(), "800", "{name}");
        assert_eq!(text_of(&thumb, "Thumb::Image::Height").unwrap(), "400", "{name}");
    }
}

/// A PNG header claiming 40000 x 40000 px: past the decoder's side limit,
/// so the helper refuses it before it allocates anything.
#[test]
#[ignore = "needs bubblewrap and user namespaces: the isla-files-sandbox check"]
fn oversized_image_is_refused_in_the_sandbox() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let mut bomb = Vec::new();
    {
        let mut encoder = png::Encoder::new(&mut bomb, 1, 1);
        encoder.set_color(png::ColorType::Grayscale);
        encoder.set_depth(png::BitDepth::Eight);
        let mut writer = encoder.write_header().unwrap();
        writer.write_image_data(&[0]).unwrap();
        writer.finish().unwrap();
    }
    // IHDR is bytes 16..24 (width, height), its CRC follows; the decoder
    // checks the CRC, so fix it up.
    bomb[16..20].copy_from_slice(&40000u32.to_be_bytes());
    bomb[20..24].copy_from_slice(&40000u32.to_be_bytes());
    let crc = crc32(&bomb[12..29]);
    bomb[29..33].copy_from_slice(&crc.to_be_bytes());
    let path = dir.path().join("bomb.png");
    std::fs::write(&path, &bomb).unwrap();
    assert_eq!(make(&path, Size::Large, &root), None);
    let marker = root.join("fail/isla-files").join(format!("{}.png", md5_hex(&uri_for(&path))));
    assert!(marker.exists(), "an oversized image gets a fail marker");
}

fn crc32(bytes: &[u8]) -> u32 {
    let mut crc = !0u32;
    for byte in bytes {
        crc ^= u32::from(*byte);
        for _ in 0..8 {
            crc = if crc & 1 == 1 { (crc >> 1) ^ 0xEDB8_8320 } else { crc >> 1 };
        }
    }
    !crc
}
