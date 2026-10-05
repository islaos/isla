//! Recent files from `$XDG_DATA_HOME/recently-used.xbel` (the file GTK
//! apps share), and recording the files the island opens in it.

use std::io::Write;
use std::os::unix::fs::OpenOptionsExt;
use std::path::{Path, PathBuf};
use std::sync::Mutex;

use anyhow::{Context, Result, anyhow};
use percent_encoding::percent_decode_str;
use quick_xml::escape::escape;
use quick_xml::events::{BytesStart, Event};
use quick_xml::reader::Reader;
use serde_json::Value;

use super::sys;

/// One `<bookmark>`: its href and when it was last modified or visited.
#[derive(Debug, PartialEq)]
pub struct Bookmark {
    pub href: String,
    pub used: i64,
}

fn xbel_path() -> PathBuf {
    sys::data_home().join("recently-used.xbel")
}

fn parse_time(value: &str) -> i64 {
    chrono::DateTime::parse_from_rfc3339(value.trim()).map(|t| t.timestamp()).unwrap_or(0)
}

fn attr(tag: &BytesStart, key: &[u8]) -> Option<String> {
    tag.attributes()
        .flatten()
        .find(|a| a.key.as_ref() == key)
        .and_then(|a| a.unescape_value().ok())
        .map(|v| v.into_owned())
}

/// Every bookmark of an xbel document, newest first.
pub fn parse_xbel(text: &str) -> Vec<Bookmark> {
    let mut reader = Reader::from_str(text);
    let mut out = Vec::new();
    loop {
        match reader.read_event() {
            Ok(Event::Start(tag) | Event::Empty(tag)) if tag.name().as_ref() == b"bookmark" => {
                let Some(href) = attr(&tag, b"href") else { continue };
                let used = [b"modified".as_slice(), b"visited", b"added"]
                    .iter()
                    .filter_map(|k| attr(&tag, k))
                    .map(|v| parse_time(&v))
                    .max()
                    .unwrap_or(0);
                out.push(Bookmark { href, used });
            }
            Ok(Event::Eof) | Err(_) => break,
            _ => {}
        }
    }
    out.sort_by_key(|b| std::cmp::Reverse(b.used));
    out
}

/// The local path of a `file://` href.
fn href_path(href: &str) -> Option<PathBuf> {
    let rest = href.strip_prefix("file://")?;
    // `file://host/path` is not ours; `file:///path` has an empty host.
    let path = rest.strip_prefix("localhost").unwrap_or(rest);
    if !path.starts_with('/') {
        return None;
    }
    Some(PathBuf::from(percent_decode_str(path).decode_utf8().ok()?.into_owned()))
}

/// Recent files that still exist, newest first: Entry plus `used`.
pub fn recents(limit: usize) -> Vec<Value> {
    let text = std::fs::read_to_string(xbel_path()).unwrap_or_default();
    parse_xbel(&text)
        .into_iter()
        .filter_map(|b| {
            let path = href_path(&b.href)?;
            let mut entry = crate::entry::entry(&path, false)?;
            entry.as_object_mut()?.insert("used".into(), b.used.into());
            Some(entry)
        })
        .take(limit)
        .collect()
}

fn now_stamp() -> String {
    chrono::Utc::now().format("%Y-%m-%dT%H:%M:%S%.6fZ").to_string()
}

/// A start or empty tag rebuilt with some attribute values replaced (or
/// added), keeping the others as they were.
fn retag(tag: &BytesStart, set: &[(&str, &str)], empty: bool) -> String {
    let mut out = format!("<{}", String::from_utf8_lossy(tag.name().as_ref()));
    let mut done = Vec::new();
    for a in tag.attributes().flatten() {
        let key = String::from_utf8_lossy(a.key.as_ref()).into_owned();
        let value = match set.iter().find(|(k, _)| *k == key) {
            Some((k, v)) => {
                done.push(*k);
                (*v).to_owned()
            }
            None => a.unescape_value().map(|v| v.into_owned()).unwrap_or_default(),
        };
        out.push_str(&format!(" {key}=\"{}\"", escape(value.as_str())));
    }
    for (k, v) in set.iter().filter(|(k, _)| !done.contains(k)) {
        out.push_str(&format!(" {k}=\"{}\"", escape(*v)));
    }
    out.push_str(if empty { "/>" } else { ">" });
    out
}

fn application(app: &str, exec: &str, stamp: &str, indent: &str) -> String {
    format!(
        "{indent}<bookmark:application name=\"{}\" exec=\"{}\" modified=\"{stamp}\" count=\"1\"/>\n",
        escape(app),
        escape(format!("'{exec} %u'").as_str()),
    )
}

/// `text` (an xbel document, possibly empty) with `href` marked as used
/// now by `app`, the way GtkRecentManager records it. Everything else is
/// kept byte for byte.
pub fn add_bookmark(
    text: &str,
    href: &str,
    mime: &str,
    app: &str,
    exec: &str,
    stamp: &str,
) -> Result<String> {
    if text.trim().is_empty() {
        let body = add_bookmark(
            "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<xbel version=\"1.0\"\n      \
             xmlns:bookmark=\"http://www.freedesktop.org/standards/desktop-bookmarks\"\n      \
             xmlns:mime=\"http://www.freedesktop.org/standards/shared-mime-info\"\n>\n</xbel>",
            href,
            mime,
            app,
            exec,
            stamp,
        )?;
        return Ok(body);
    }
    let mut reader = Reader::from_str(text);
    // Edits as (start, end, replacement) byte spans of `text`.
    let mut edits: Vec<(usize, usize, String)> = Vec::new();
    let mut in_match = false;
    let mut found = false;
    let mut app_done = false;
    loop {
        let start = reader.buffer_position() as usize;
        let event = reader.read_event().map_err(|e| anyhow!("recently-used.xbel: {e}"))?;
        let end = reader.buffer_position() as usize;
        match event {
            Event::Start(tag)
                if tag.name().as_ref() == b"bookmark" && attr(&tag, b"href").as_deref() == Some(href) =>
            {
                in_match = true;
                found = true;
                edits.push((start, end, retag(&tag, &[("modified", stamp), ("visited", stamp)], false)));
            }
            Event::Empty(tag)
                if tag.name().as_ref() == b"bookmark" && attr(&tag, b"href").as_deref() == Some(href) =>
            {
                // A bare bookmark: give it the full GTK body.
                found = true;
                let open = retag(&tag, &[("modified", stamp), ("visited", stamp)], false);
                edits.push((
                    start,
                    end,
                    format!("{open}\n{}  </bookmark>", info_block(mime, app, exec, stamp)),
                ));
            }
            Event::End(tag) if tag.name().as_ref() == b"bookmark" => in_match = false,
            Event::Empty(tag) if in_match && tag.name().as_ref() == b"bookmark:application" => {
                if attr(&tag, b"name").as_deref() == Some(app) {
                    let count = attr(&tag, b"count").and_then(|c| c.parse::<u64>().ok()).unwrap_or(0) + 1;
                    let count = count.to_string();
                    edits.push((start, end, retag(&tag, &[("modified", stamp), ("count", &count)], true)));
                    app_done = true;
                }
            }
            Event::End(tag) if in_match && tag.name().as_ref() == b"bookmark:applications" && !app_done => {
                let line_start = text[..start].rfind('\n').map_or(start, |n| n + 1);
                let indent = &text[line_start..start];
                let indent =
                    if indent.trim().is_empty() { format!("{indent}  ") } else { "          ".into() };
                edits.push((line_start, line_start, application(app, exec, stamp, &indent)));
                app_done = true;
            }
            Event::End(tag) if tag.name().as_ref() == b"xbel" && !found => {
                let line_start = text[..start].rfind('\n').map_or(start, |n| n + 1);
                let at = if text[line_start..start].trim().is_empty() { line_start } else { start };
                let block = format!(
                    "  <bookmark href=\"{}\" added=\"{stamp}\" modified=\"{stamp}\" visited=\"{stamp}\">\n{}  </bookmark>\n",
                    escape(href),
                    info_block(mime, app, exec, stamp)
                );
                edits.push((at, at, block));
                found = true;
            }
            Event::Eof => break,
            _ => {}
        }
    }
    if !found {
        return Err(anyhow!("recently-used.xbel has no <xbel> element"));
    }
    let mut out = String::with_capacity(text.len() + 512);
    let mut at = 0;
    for (start, end, replacement) in edits {
        out.push_str(&text[at..start]);
        out.push_str(&replacement);
        at = end;
    }
    out.push_str(&text[at..]);
    Ok(out)
}

fn info_block(mime: &str, app: &str, exec: &str, stamp: &str) -> String {
    format!(
        "    <info>\n      <metadata owner=\"http://freedesktop.org\">\n        <mime:mime-type type=\"{}\"/>\n        \
         <bookmark:applications>\n{}        </bookmark:applications>\n      </metadata>\n    </info>\n",
        escape(mime),
        application(app, exec, stamp, "          "),
    )
}

/// Records that `path` was opened with `app` in recently-used.xbel,
/// replacing the file atomically.
pub fn record(path: &Path, app: &str, exec: &str) -> Result<()> {
    static WRITING: Mutex<()> = Mutex::new(());
    let _guard = sys::lock(&WRITING);
    let file = xbel_path();
    let text = match std::fs::read_to_string(&file) {
        Ok(text) => text,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => String::new(),
        Err(e) => return Err(e).context("reading recently-used.xbel"),
    };
    let name = path.file_name().and_then(|n| n.to_str()).unwrap_or("");
    let mime = crate::entry::mime_of(name, false);
    let href = crate::thumbs::uri_for(path);
    let updated = add_bookmark(&text, &href, &mime, app, exec, &now_stamp())?;
    write_atomic(&file, updated.as_bytes())
}

/// Writes `bytes` to a temporary file next to `file` and renames it over.
pub fn write_atomic(file: &Path, bytes: &[u8]) -> Result<()> {
    let dir = file.parent().ok_or_else(|| anyhow!("no parent for {}", file.display()))?;
    std::fs::create_dir_all(dir)?;
    let name = file.file_name().and_then(|n| n.to_str()).unwrap_or("file");
    let temp = dir.join(format!(".{name}.{}.tmp", std::process::id()));
    let result = (|| -> std::io::Result<()> {
        let mut out =
            std::fs::OpenOptions::new().write(true).create(true).truncate(true).mode(0o600).open(&temp)?;
        out.write_all(bytes)?;
        out.sync_all()?;
        std::fs::rename(&temp, file)
    })();
    if result.is_err() {
        let _ = std::fs::remove_file(&temp);
    }
    result.with_context(|| format!("writing {}", file.display()))
}

#[cfg(test)]
mod tests {
    use super::*;

    const SAMPLE: &str = r#"<?xml version="1.0" encoding="UTF-8"?>
<xbel version="1.0"
      xmlns:bookmark="http://www.freedesktop.org/standards/desktop-bookmarks"
      xmlns:mime="http://www.freedesktop.org/standards/shared-mime-info"
>
  <bookmark href="file:///tmp/old%20one.txt" added="2024-01-01T10:00:00.000000Z" modified="2024-01-01T10:00:00.000000Z" visited="2024-01-02T10:00:00.000000Z">
    <info>
      <metadata owner="http://freedesktop.org">
        <mime:mime-type type="text/plain"/>
        <bookmark:applications>
          <bookmark:application name="Text Editor" exec="&apos;gnome-text-editor %u&apos;" modified="2024-01-01T10:00:00.000000Z" count="2"/>
        </bookmark:applications>
      </metadata>
    </info>
  </bookmark>
  <bookmark href="file:///tmp/new.png" added="2024-03-01T10:00:00Z" modified="2024-03-01T10:00:00Z" visited="2024-03-01T10:00:00Z">
  </bookmark>
  <bookmark href="https://example.com/" added="2024-04-01T10:00:00Z" modified="2024-04-01T10:00:00Z" visited="2024-04-01T10:00:00Z"/>
</xbel>
"#;

    #[test]
    fn parses_newest_first() {
        let marks = parse_xbel(SAMPLE);
        assert_eq!(marks.len(), 3);
        assert_eq!(marks[0].href, "https://example.com/");
        assert_eq!(marks[1].href, "file:///tmp/new.png");
        assert_eq!(marks[2].href, "file:///tmp/old%20one.txt");
        assert_eq!(marks[2].used, parse_time("2024-01-02T10:00:00Z"));
        assert_eq!(href_path(&marks[2].href), Some(PathBuf::from("/tmp/old one.txt")));
        assert_eq!(href_path("https://example.com/"), None);
        assert_eq!(href_path("file://otherhost/x"), None);
    }

    #[test]
    fn updates_existing_bookmark() {
        let stamp = "2025-05-05T05:05:05.000000Z";
        let out = add_bookmark(SAMPLE, "file:///tmp/old%20one.txt", "text/plain", "Text Editor", "x", stamp)
            .unwrap();
        assert!(out.contains(&format!("modified=\"{stamp}\" visited=\"{stamp}\"")), "{out}");
        assert!(out.contains("count=\"3\""), "{out}");
        assert!(out.contains("exec=\"&apos;gnome-text-editor %u&apos;\""));
        // Untouched parts stay byte for byte.
        assert!(out.contains(r#"<bookmark href="https://example.com/" added="2024-04-01T10:00:00Z""#));
        assert_eq!(parse_xbel(&out)[0].href, "file:///tmp/old%20one.txt");

        let out = add_bookmark(SAMPLE, "file:///tmp/old%20one.txt", "text/plain", "Viewer", "viewer", stamp)
            .unwrap();
        assert!(
            out.contains("<bookmark:application name=\"Viewer\" exec=\"&apos;viewer %u&apos;\""),
            "{out}"
        );
        assert!(out.contains("count=\"2\""));
    }

    #[test]
    fn adds_new_bookmark() {
        let stamp = "2025-05-05T05:05:05.000000Z";
        let out = add_bookmark(SAMPLE, "file:///tmp/a&b.pdf", "application/pdf", "Papers", "papers", stamp)
            .unwrap();
        let marks = parse_xbel(&out);
        assert_eq!(marks.len(), 4);
        assert_eq!(marks[0].href, "file:///tmp/a&b.pdf");
        assert!(out.contains("href=\"file:///tmp/a&amp;b.pdf\""));
        assert!(out.ends_with("  </bookmark>\n</xbel>\n"), "{out}");

        let fresh = add_bookmark("", "file:///tmp/x.txt", "text/plain", "Editor", "ed", stamp).unwrap();
        assert_eq!(parse_xbel(&fresh).len(), 1);
        assert!(fresh.starts_with("<?xml"));
    }

    #[test]
    fn atomic_write() {
        let dir = tempfile::tempdir().unwrap();
        let file = dir.path().join("sub/x.json");
        write_atomic(&file, b"one").unwrap();
        write_atomic(&file, b"two").unwrap();
        assert_eq!(std::fs::read_to_string(&file).unwrap(), "two");
        assert_eq!(std::fs::read_dir(dir.path().join("sub")).unwrap().count(), 1);
    }
}
