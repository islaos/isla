//! An item's project.json read from its bytes (at most 64 KiB): the fields
//! the library uses, cleaned, and the rule a video's `file` must pass.

use serde_json::Value;

use super::super::text;

/// project.json's cap: 64 KiB are read and one byte more tells too large.
pub const MAX_SIZE: usize = 64 * 1024;

#[derive(Debug, Default, PartialEq)]
pub struct Project {
    /// `type`, lowercased, "" when missing.
    pub kind: String,
    /// `file` when it is a string.
    pub file: Option<String>,
    /// Cleaned, at most 120 characters, "" when missing.
    pub title: String,
    pub tags: Vec<String>,
    pub rating: String,
}

/// The project, or None when the bytes are not a JSON object.
pub fn parse(bytes: &[u8]) -> Option<Project> {
    if bytes.len() > MAX_SIZE {
        return None;
    }
    let value: Value = serde_json::from_slice(bytes).ok()?;
    let object = value.as_object()?;
    let string = |key: &str| object.get(key).and_then(Value::as_str);
    let tags = object.get("tags").and_then(Value::as_array).into_iter().flatten().filter_map(Value::as_str);
    Some(Project {
        kind: text::clean(string("type").unwrap_or(""), 40).to_ascii_lowercase(),
        file: string("file").map(str::to_string),
        title: text::clean(string("title").unwrap_or(""), 120),
        tags: text::tags(tags),
        rating: text::clean(string("contentrating").unwrap_or(""), 40),
    })
}

/// The why-not of a type that is not a video.
pub fn type_reason(kind: &str) -> &'static str {
    match kind {
        "scene" => "scene",
        "web" => "web",
        "application" => "application",
        _ => "type",
    }
}

/// `file`'s parts when it is a relative path of plain parts: no empty, `.`
/// or `..` part, no leading `/`, no backslash, no control character.
pub fn parts(file: &str) -> Option<Vec<&str>> {
    let plain = !file.is_empty() && !file.contains('\\') && !file.chars().any(char::is_control);
    let parts: Vec<&str> = file.split('/').collect();
    let ok = plain && parts.iter().all(|part| !part.is_empty() && *part != "." && *part != "..");
    ok.then_some(parts)
}

/// A video's extension: mp4, webm or mkv, any case.
pub fn video_name(name: &str) -> bool {
    name.rsplit_once('.').is_some_and(|(stem, ext)| {
        !stem.is_empty() && ["mp4", "webm", "mkv"].contains(&ext.to_ascii_lowercase().as_str())
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_the_fields() {
        let json = br#"{"type":"Video","file":"rain.mp4","title":"Rain\u202e\u0007y","tags":["Nature",3,""],
                        "contentrating":"Everyone","preview":"p.gif"}"#;
        let project = parse(json).unwrap();
        assert_eq!(project.kind, "video");
        assert_eq!(project.file.as_deref(), Some("rain.mp4"));
        assert_eq!(project.title, "Rainy");
        assert_eq!(project.tags, ["Nature"]);
        assert_eq!(project.rating, "Everyone");
        assert_eq!(parse(b"{}"), Some(Project::default()));
        assert_eq!(parse(br#"{"file":5}"#).unwrap().file, None);
    }

    #[test]
    fn refuses_bad_json() {
        assert_eq!(parse(b"{"), None);
        assert_eq!(parse(b"[1]"), None);
        assert_eq!(parse(b""), None);
        let big = format!(r#"{{"title":"{}"}}"#, "x".repeat(MAX_SIZE));
        assert_eq!(parse(big.as_bytes()), None);
    }

    #[test]
    fn files_are_plain_relative_paths() {
        assert_eq!(parts("rain.mp4"), Some(vec!["rain.mp4"]));
        assert_eq!(parts("sub/clip.mp4"), Some(vec!["sub", "clip.mp4"]));
        for bad in
            ["", "/etc/x.mp4", "../x.mp4", "a/../x.mp4", "./x.mp4", "a//x.mp4", "a\\x.mp4", "x\n.mp4", "a/"]
        {
            assert_eq!(parts(bad), None, "{bad:?}");
        }
    }

    #[test]
    fn videos_by_extension() {
        assert!(video_name("a.mp4") && video_name("a.WebM") && video_name("a.b.mkv"));
        assert!(
            !video_name("a.exe") && !video_name(".mp4") && !video_name("mp4") && !video_name("a.mp4.exe")
        );
    }
}
