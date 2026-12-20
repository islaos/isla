//! Tests for recents: xbel parsing, exact bookmark edits, atomic writes.

use super::parse::parse_time;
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
    let out =
        add_bookmark(SAMPLE, "file:///tmp/old%20one.txt", "text/plain", "Text Editor", "x", stamp).unwrap();
    assert!(out.contains(&format!("modified=\"{stamp}\" visited=\"{stamp}\"")), "{out}");
    assert!(out.contains("count=\"3\""), "{out}");
    assert!(out.contains("exec=\"&apos;gnome-text-editor %u&apos;\""));
    // Untouched parts stay byte for byte.
    assert!(out.contains(r#"<bookmark href="https://example.com/" added="2024-04-01T10:00:00Z""#));
    assert_eq!(parse_xbel(&out)[0].href, "file:///tmp/old%20one.txt");

    let out =
        add_bookmark(SAMPLE, "file:///tmp/old%20one.txt", "text/plain", "Viewer", "viewer", stamp).unwrap();
    assert!(out.contains("<bookmark:application name=\"Viewer\" exec=\"&apos;viewer %u&apos;\""), "{out}");
    assert!(out.contains("count=\"2\""));
}

#[test]
fn adds_new_bookmark() {
    let stamp = "2025-05-05T05:05:05.000000Z";
    let out =
        add_bookmark(SAMPLE, "file:///tmp/a&b.pdf", "application/pdf", "Papers", "papers", stamp).unwrap();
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
    write_atomic(&file, b"one", 0o600).unwrap();
    write_atomic(&file, b"two", 0o600).unwrap();
    assert_eq!(std::fs::read_to_string(&file).unwrap(), "two");
    assert_eq!(std::fs::read_dir(dir.path().join("sub")).unwrap().count(), 1);
}

mod pins;
