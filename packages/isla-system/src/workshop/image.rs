//! A preview's checks: the magic bytes (JPEG, PNG, GIF, WEBP) and the
//! dimensions in its header (PNG IHDR, GIF screen, JPEG SOFn, WEBP VP8,
//! VP8L, VP8X), read from untrusted bytes without ever panicking.

/// The extension an image's first bytes call for.
pub fn magic(head: &[u8]) -> Option<&'static str> {
    if head.starts_with(&[0xFF, 0xD8, 0xFF]) {
        Some("jpg")
    } else if head.starts_with(&[0x89, b'P', b'N', b'G', 0x0D, 0x0A, 0x1A, 0x0A]) {
        Some("png")
    } else if head.starts_with(b"GIF87a") || head.starts_with(b"GIF89a") {
        Some("gif")
    } else if head.len() >= 12 && head.starts_with(b"RIFF") && &head[8..12] == b"WEBP" {
        Some("webp")
    } else {
        None
    }
}

fn be16(data: &[u8], at: usize) -> Option<u32> {
    let b = data.get(at..at + 2)?;
    Some(u32::from(b[0]) << 8 | u32::from(b[1]))
}

fn le(data: &[u8], at: usize, len: usize) -> Option<u32> {
    let b = data.get(at..at + len)?;
    Some(b.iter().rev().fold(0, |acc, &byte| acc << 8 | u32::from(byte)))
}

/// Width and height from the header, None when it is cut short or bad.
pub fn dimensions(data: &[u8]) -> Option<(u32, u32)> {
    match magic(data)? {
        "png" => (data.get(12..16)? == b"IHDR").then_some((be32(data, 16)?, be32(data, 20)?)),
        "gif" => Some((le(data, 6, 2)?, le(data, 8, 2)?)),
        "jpg" => jpeg(data),
        _ => webp(data),
    }
}

fn be32(data: &[u8], at: usize) -> Option<u32> {
    let b = data.get(at..at + 4)?;
    Some(u32::from_be_bytes([b[0], b[1], b[2], b[3]]))
}

/// Walks the JPEG's segments to the first SOFn.
fn jpeg(data: &[u8]) -> Option<(u32, u32)> {
    let mut at = 2;
    loop {
        if *data.get(at)? != 0xFF {
            return None;
        }
        while *data.get(at)? == 0xFF {
            at += 1;
        }
        let marker = *data.get(at)?;
        at += 1;
        match marker {
            0x01 | 0xD0..=0xD7 => continue,
            0xD8..=0xDA => return None,
            0xC0..=0xCF if !matches!(marker, 0xC4 | 0xC8 | 0xCC) => {
                return Some((be16(data, at + 5)?, be16(data, at + 3)?));
            }
            _ => at += usize::try_from(be16(data, at)?).ok()?,
        }
    }
}

fn webp(data: &[u8]) -> Option<(u32, u32)> {
    match data.get(12..16)? {
        b"VP8 " => {
            (data.get(23..26)? == [0x9D, 0x01, 0x2A]).then_some(())?;
            Some((le(data, 26, 2)? & 0x3FFF, le(data, 28, 2)? & 0x3FFF))
        }
        b"VP8L" => {
            (*data.get(20)? == 0x2F).then_some(())?;
            let bits = le(data, 21, 4)?;
            Some(((bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1))
        }
        b"VP8X" => Some((le(data, 24, 3)? + 1, le(data, 27, 3)? + 1)),
        _ => None,
    }
}

#[cfg(test)]
mod tests {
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
        let samples =
            [png(1, 1), jpeg(), riff(b"VP8L", &[0x2F, 1, 2, 3, 4]), b"GIF89a\x80\x07\x38\x04".to_vec()];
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
}
