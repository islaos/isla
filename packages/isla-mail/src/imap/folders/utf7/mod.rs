//! Modified UTF-7 (RFC 3501) for mailbox names.

use base64::Engine;
use base64::engine::general_purpose::STANDARD_NO_PAD;

/// Modified UTF-7 to text: `&...-` runs are base64 (`,` for `/`) UTF-16.
pub fn decode(wire: &str) -> String {
    let mut out = String::new();
    let mut rest = wire;
    while let Some(start) = rest.find('&') {
        out.push_str(&rest[..start]);
        let tail = &rest[start + 1..];
        let end = tail.find('-').unwrap_or(tail.len());
        let run = &tail[..end];
        if run.is_empty() {
            out.push('&');
        } else {
            let bytes = STANDARD_NO_PAD.decode(run.replace(',', "/")).unwrap_or_default();
            let units: Vec<u16> = bytes.as_chunks::<2>().0.iter().map(|p| u16::from_be_bytes(*p)).collect();
            out.push_str(&String::from_utf16_lossy(&units));
        }
        rest = tail.get(end + 1..).unwrap_or_default();
    }
    out.push_str(rest);
    out
}

/// Text to modified UTF-7.
pub fn encode(text: &str) -> String {
    let mut out = String::new();
    let mut run: Vec<u16> = Vec::new();
    let flush = |run: &mut Vec<u16>, out: &mut String| {
        if !run.is_empty() {
            let bytes: Vec<u8> = run.iter().flat_map(|u| u.to_be_bytes()).collect();
            out.push('&');
            out.push_str(&STANDARD_NO_PAD.encode(bytes).replace('/', ","));
            out.push('-');
            run.clear();
        }
    };
    for c in text.chars() {
        if (' '..='~').contains(&c) {
            flush(&mut run, &mut out);
            if c == '&' {
                out.push_str("&-");
            } else {
                out.push(c);
            }
        } else {
            run.extend(c.encode_utf16(&mut [0; 2]).iter());
        }
    }
    flush(&mut run, &mut out);
    out
}

#[cfg(test)]
mod tests;
