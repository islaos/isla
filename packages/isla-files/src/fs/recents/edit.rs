//! Marking a file as used in a recently-used.xbel document the way
//! GtkRecentManager does, as byte span edits that keep the rest as it was.

use anyhow::{Result, anyhow};
use quick_xml::escape::escape;
use quick_xml::events::{BytesStart, Event};
use quick_xml::reader::Reader;

use super::parse::attr;

/// The document a missing or empty recently-used.xbel starts from.
const EMPTY_XBEL: &str = "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<xbel version=\"1.0\"\n      \
                          xmlns:bookmark=\"http://www.freedesktop.org/standards/desktop-bookmarks\"\n      \
                          xmlns:mime=\"http://www.freedesktop.org/standards/shared-mime-info\"\n>\n</xbel>";

/// `text` (an xbel document, possibly empty) with `href` marked as used
/// now by `app`, the way GtkRecentManager records it. Everything else is
/// kept byte for byte.
pub(super) fn add_bookmark(
    text: &str,
    href: &str,
    mime: &str,
    app: &str,
    exec: &str,
    stamp: &str,
) -> Result<String> {
    if text.trim().is_empty() {
        return add_bookmark(EMPTY_XBEL, href, mime, app, exec, stamp);
    }
    let mut editor = Editor {
        text,
        href,
        mime,
        app,
        exec,
        stamp,
        edits: Vec::new(),
        in_match: false,
        found: false,
        app_done: false,
    };
    let mut reader = Reader::from_str(text);
    loop {
        let start = reader.buffer_position() as usize;
        let event = reader.read_event().map_err(|e| anyhow!("recently-used.xbel: {e}"))?;
        let end = reader.buffer_position() as usize;
        if let Event::Eof = event {
            break;
        }
        editor.step(event, start, end);
    }
    if !editor.found {
        return Err(anyhow!("recently-used.xbel has no <xbel> element"));
    }
    Ok(splice(text, editor.edits))
}

/// The edits for one document, gathered while reading it.
struct Editor<'a> {
    text: &'a str,
    href: &'a str,
    mime: &'a str,
    app: &'a str,
    exec: &'a str,
    stamp: &'a str,
    /// Edits as (start, end, replacement) byte spans of `text`.
    edits: Vec<(usize, usize, String)>,
    /// Inside the `<bookmark>` for `href`.
    in_match: bool,
    /// The bookmark for `href` is there, or a new one was added.
    found: bool,
    /// `app` is recorded in that bookmark's applications.
    app_done: bool,
}

impl Editor<'_> {
    /// Records the edits one event of the document calls for.
    fn step(&mut self, event: Event<'_>, start: usize, end: usize) {
        match event {
            Event::Start(tag) if self.is_target(&tag) => self.mark_used(&tag, start, end),
            Event::Empty(tag) if self.is_target(&tag) => self.fill_bare(&tag, start, end),
            Event::Empty(tag) if self.in_match && tag.name().as_ref() == b"bookmark:application" => {
                self.bump_app(&tag, start, end)
            }
            Event::End(tag) => self.close(tag.name().as_ref(), start),
            _ => {}
        }
    }

    fn is_target(&self, tag: &BytesStart) -> bool {
        tag.name().as_ref() == b"bookmark" && attr(tag, b"href").as_deref() == Some(self.href)
    }

    fn used_now(&self, tag: &BytesStart) -> String {
        retag(tag, &[("modified", self.stamp), ("visited", self.stamp)], false)
    }

    fn info(&self) -> String {
        info_block(self.mime, self.app, self.exec, self.stamp)
    }
}

mod text;
use text::*;

mod marks;
