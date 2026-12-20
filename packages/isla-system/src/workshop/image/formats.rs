//! The dimensions in a JPEG's SOFn and a WEBP's VP8, VP8L and VP8X headers.

use super::{be16, le};

/// Walks the JPEG's segments to the first SOFn.
pub(super) fn jpeg(data: &[u8]) -> Option<(u32, u32)> {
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

pub(super) fn webp(data: &[u8]) -> Option<(u32, u32)> {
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
