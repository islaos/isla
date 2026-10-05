//! Parsing `avahi-browse -p` output for `_uscan._tcp` into eSCL scanners:
//! resolved lines, DNS-SD label escapes and TXT records.

use std::collections::HashMap;
use std::net::IpAddr;

#[derive(Clone, Debug, PartialEq)]
pub struct Scanner {
    pub name: String,
    pub url: String,
    pub model: String,
}

/// One resolved avahi-browse line and where it came from.
struct Found {
    scanner: Scanner,
    key: String,
    ipv4: bool,
}

/// Parses `avahi-browse -p` output: resolved (`=`) lines become scanners,
/// one per device (TXT `UUID`, else the service name), preferring an IPv4
/// address since the same device shows up once per interface and family.
pub fn parse_avahi(lines: &[String]) -> Vec<Scanner> {
    let mut found: Vec<Found> = Vec::new();
    for line in lines {
        let Some(item) = parse_avahi_line(line) else { continue };
        match found.iter_mut().find(|f| f.key == item.key) {
            Some(existing) if !existing.ipv4 && item.ipv4 => *existing = item,
            Some(_) => {}
            None => found.push(item),
        }
    }
    found.into_iter().map(|f| f.scanner).collect()
}

fn parse_avahi_line(line: &str) -> Option<Found> {
    // =;iface;protocol;name;type;domain;host;address;port;txt
    let fields: Vec<&str> = line.splitn(10, ';').collect();
    if fields.len() < 9 || fields[0] != "=" {
        return None;
    }
    let name = unescape_dns(fields[3]);
    let host = unescape_dns(fields[6]);
    let address = fields[7];
    let port: u16 = fields[8].parse().ok()?;
    let txt = fields.get(9).map(|t| parse_txt(t)).unwrap_or_default();
    let ip: Option<IpAddr> = address.parse().ok();
    let authority = match ip {
        Some(IpAddr::V4(v4)) => v4.to_string(),
        // A link-local address needs a zone the URL cannot carry; the
        // host name resolves through mDNS instead.
        Some(IpAddr::V6(v6)) if (v6.segments()[0] & 0xffc0) == 0xfe80 => {
            host.trim_end_matches('.').to_owned()
        }
        Some(IpAddr::V6(v6)) => format!("[{v6}]"),
        None => host.trim_end_matches('.').to_owned(),
    };
    let root = txt.get("rs").map(|s| s.trim_matches('/')).unwrap_or("eSCL");
    let url = if root.is_empty() {
        format!("http://{authority}:{port}")
    } else {
        format!("http://{authority}:{port}/{root}")
    };
    let key = txt.get("uuid").map(|u| u.to_ascii_lowercase()).unwrap_or_else(|| name.clone());
    let model = txt.get("ty").cloned().unwrap_or_else(|| name.clone());
    Some(Found { scanner: Scanner { name, url, model }, key, ipv4: matches!(ip, Some(IpAddr::V4(_))) })
}

/// DNS-SD labels as avahi prints them: `\032` is a decimal byte, `\.` a
/// literal character.
pub(super) fn unescape_dns(text: &str) -> String {
    let bytes = text.as_bytes();
    let mut out = Vec::with_capacity(bytes.len());
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] == b'\\' && i + 1 < bytes.len() {
            let digits = bytes.get(i + 1..i + 4).filter(|d| d.iter().all(u8::is_ascii_digit));
            if let Some(n) = digits.and_then(|d| std::str::from_utf8(d).ok()?.parse::<u8>().ok()) {
                out.push(n);
                i += 4;
            } else {
                out.push(bytes[i + 1]);
                i += 2;
            }
        } else {
            out.push(bytes[i]);
            i += 1;
        }
    }
    String::from_utf8_lossy(&out).into_owned()
}

/// `"k=v" "k2=v 2"` into a map with lowercase keys.
fn parse_txt(text: &str) -> HashMap<String, String> {
    let mut map = HashMap::new();
    let mut chars = text.chars();
    while let Some(c) = chars.next() {
        if c != '"' {
            continue;
        }
        let mut item = String::new();
        while let Some(c) = chars.next() {
            match c {
                '"' => break,
                '\\' => item.extend(chars.next()),
                c => item.push(c),
            }
        }
        if let Some((k, v)) = item.split_once('=') {
            map.insert(k.to_ascii_lowercase(), v.to_owned());
        }
    }
    map
}
