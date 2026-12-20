//! Reading inotify's event buffer and recognising video nodes.

/// `video` and a number: V4L2's capture and output nodes, never
/// `video-something` links or other devices.
pub fn is_video(name: &[u8]) -> bool {
    name.strip_prefix(b"video").is_some_and(|n| !n.is_empty() && n.iter().all(u8::is_ascii_digit))
}

pub(super) fn as_bytes(buf: &[u64]) -> &[u8] {
    // SAFETY: u64 has no padding, and u8 has no alignment needs.
    unsafe { std::slice::from_raw_parts(buf.as_ptr().cast(), std::mem::size_of_val(buf)) }
}

/// `(wd, mask, name)` per `inotify_event` in `bytes`; the name without its
/// NUL padding, empty for an event on the watched file itself.
pub fn events(bytes: &[u8]) -> impl Iterator<Item = (i32, u32, &[u8])> {
    const HEAD: usize = 16;
    let mut at = 0;
    std::iter::from_fn(move || {
        let head = bytes.get(at..at + HEAD)?;
        let wd = i32::from_ne_bytes(head[0..4].try_into().ok()?);
        let mask = u32::from_ne_bytes(head[4..8].try_into().ok()?);
        let len = u32::from_ne_bytes(head[12..16].try_into().ok()?) as usize;
        let raw = bytes.get(at + HEAD..at + HEAD + len)?;
        at += HEAD + len;
        let end = raw.iter().position(|&b| b == 0).unwrap_or(raw.len());
        Some((wd, mask, &raw[..end]))
    })
}
