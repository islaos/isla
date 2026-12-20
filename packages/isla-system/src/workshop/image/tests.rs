// Tests of the workshop image helpers.

use super::*;

fn png(w: u32, h: u32) -> Vec<u8> {
    let mut out = b"\x89PNG\r\n\x1a\n\0\0\0\rIHDR".to_vec();
    out.extend(w.to_be_bytes());
    out.extend(h.to_be_bytes());
    out
}

fn jpeg() -> Vec<u8> {
    let mut out = vec![0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x4A, 0x46];
    out.extend([0xFF, 0xFF, 0xC4, 0x00, 0x03, 0x00]);
    out.extend([0xFF, 0xC2, 0x00, 0x11, 0x08, 0x04, 0x38, 0x07, 0x80, 0x03]);
    out
}

fn riff(chunk: &[u8], body: &[u8]) -> Vec<u8> {
    let mut out = b"RIFF\0\0\0\0WEBP".to_vec();
    out.extend(chunk);
    out.extend([0u8; 4]);
    out.extend(body);
    out
}

#[test]
fn knows_images_by_their_first_bytes() {
    assert_eq!(magic(b"GIF89a\x01\0"), Some("gif"));
    assert_eq!(magic(b"GIF87a"), Some("gif"));
    assert_eq!(magic(b"GIF88a"), None);
    assert_eq!(magic(&[0xFF, 0xD8, 0xFF]), Some("jpg"));
    assert_eq!(magic(b"RIFF\0\0\0\0WAVE"), None);
    assert_eq!(magic(b""), None);
}

#[test]
fn reads_every_header() {
    assert_eq!(dimensions(&png(1920, 1080)), Some((1920, 1080)));
    assert_eq!(dimensions(b"GIF89a\x80\x07\x38\x04\0"), Some((1920, 1080)));
    assert_eq!(dimensions(&jpeg()), Some((1920, 1080)));
    let vp8 = riff(b"VP8 ", &[0, 0, 0, 0x9D, 0x01, 0x2A, 0x80, 0x07, 0x38, 0x04]);
    assert_eq!(dimensions(&vp8), Some((1920, 1080)));
    let bits: u32 = 1919 | (1079 << 14);
    let mut lossless = vec![0x2F];
    lossless.extend(bits.to_le_bytes());
    assert_eq!(dimensions(&riff(b"VP8L", &lossless)), Some((1920, 1080)));
    let extended = [0, 0, 0, 0, 0x7F, 0x07, 0, 0x37, 0x04, 0];
    assert_eq!(dimensions(&riff(b"VP8X", &extended)), Some((1920, 1080)));
    assert_eq!(dimensions(&png(100_000, 3)), Some((100_000, 3)));
}

#[test]
fn cut_or_bad_headers_give_nothing() {
    let samples = [png(1, 1), jpeg(), riff(b"VP8L", &[0x2F, 1, 2, 3, 4]), b"GIF89a\x80\x07\x38\x04".to_vec()];
    for sample in &samples {
        for cut in 0..sample.len() - 1 {
            let _ = dimensions(&sample[..cut]);
        }
    }
    assert_eq!(dimensions(&png(1, 1)[..20]), None);
    assert_eq!(dimensions(&jpeg()[..12]), None);
    assert_eq!(dimensions(&[0xFF, 0xD8, 0xFF, 0xDA, 0, 2]), None, "scan before a frame");
    assert_eq!(dimensions(&[0xFF, 0xD8, 0xFF, 0xE0, 0xFF, 0xFF]), None, "a huge segment");
    assert_eq!(dimensions(&riff(b"VP8 ", &[0, 0, 0, 1, 2, 3, 4, 5, 6, 7])), None);
    assert_eq!(dimensions(&riff(b"ABCD", &[0; 12])), None);
}
