//! URIs from other apps (`file://`, `trash:`, `recent:`) as the paths and
//! places Files browses.

use percent_encoding::percent_decode_str;

/// `file:///a%20b` to `/a b`; plain absolute paths pass. The trash and
/// recent files map to Files' own places.
pub fn uri_to_path(uri: &str) -> Option<String> {
    if uri.starts_with('/') {
        return Some(uri.to_owned());
    }
    let (scheme, rest) = uri.split_once(':')?;
    match scheme {
        "file" => {
            // file:///p and file://localhost/p.
            let rest = rest.strip_prefix("//")?;
            let path = &rest[rest.find('/')?..];
            Some(percent_decode_str(path).decode_utf8_lossy().into_owned())
        }
        "trash" => Some("trash:".into()),
        "recent" => Some("recent:".into()),
        _ => None,
    }
}

pub(super) fn uris_to_paths(uris: &[String]) -> Vec<String> {
    uris.iter().filter_map(|u| uri_to_path(u.trim())).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn uris_become_paths() {
        assert_eq!(uri_to_path("file:///home/u/a%20b.txt").as_deref(), Some("/home/u/a b.txt"));
        assert_eq!(uri_to_path("file://localhost/tmp/x").as_deref(), Some("/tmp/x"));
        assert_eq!(uri_to_path("/tmp/y").as_deref(), Some("/tmp/y"));
        assert_eq!(uri_to_path("trash:///").as_deref(), Some("trash:"));
        assert_eq!(uri_to_path("smb://host/share"), None);
    }
}
