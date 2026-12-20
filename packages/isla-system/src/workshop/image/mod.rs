//! A preview's checks: the magic bytes (JPEG, PNG, GIF, WEBP) and the
//! dimensions in its header (PNG IHDR, GIF screen, JPEG SOFn, WEBP VP8,
//! VP8L, VP8X), read from untrusted bytes without ever panicking.

mod formats;
#[cfg(test)]
mod tests;

use formats::{jpeg, webp};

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

pub(super) fn be16(data: &[u8], at: usize) -> Option<u32> {
    let b = data.get(at..at + 2)?;
    Some(u32::from(b[0]) << 8 | u32::from(b[1]))
}

pub(super) fn le(data: &[u8], at: usize, len: usize) -> Option<u32> {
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
