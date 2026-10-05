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

    fn mark_used(&mut self, tag: &BytesStart, start: usize, end: usize) {
        self.in_match = true;
        self.found = true;
        self.edits.push((start, end, self.used_now(tag)));
    }

    /// A bare bookmark: give it the full GTK body.
    fn fill_bare(&mut self, tag: &BytesStart, start: usize, end: usize) {
        self.found = true;
        let open = self.used_now(tag);
        self.edits.push((start, end, format!("{open}\n{}  </bookmark>", self.info())));
    }

    fn bump_app(&mut self, tag: &BytesStart, start: usize, end: usize) {
        if attr(tag, b"name").as_deref() != Some(self.app) {
            return;
        }
        let count = attr(tag, b"count").and_then(|c| c.parse::<u64>().ok()).unwrap_or(0) + 1;
        let count = count.to_string();
        self.edits.push((start, end, retag(tag, &[("modified", self.stamp), ("count", &count)], true)));
        self.app_done = true;
    }

    fn close(&mut self, name: &[u8], start: usize) {
        match name {
            b"bookmark" => self.in_match = false,
            b"bookmark:applications" if self.in_match && !self.app_done => self.add_app(start),
            b"xbel" if !self.found => self.add_new(start),
            _ => {}
        }
    }

    /// `app` joins the applications that closes at `start`.
    fn add_app(&mut self, start: usize) {
        let line_start = line_start(self.text, start);
        let indent = &self.text[line_start..start];
        let indent = if indent.trim().is_empty() { format!("{indent}  ") } else { "          ".into() };
        self.edits.push((line_start, line_start, application(self.app, self.exec, self.stamp, &indent)));
        self.app_done = true;
    }

    /// A new bookmark before the `</xbel>` at `start`.
    fn add_new(&mut self, start: usize) {
        let line_start = line_start(self.text, start);
        let at = if self.text[line_start..start].trim().is_empty() { line_start } else { start };
        let stamp = self.stamp;
        let block = format!(
            "  <bookmark href=\"{}\" added=\"{stamp}\" modified=\"{stamp}\" visited=\"{stamp}\">\n{}  </bookmark>\n",
            escape(self.href),
            self.info()
        );
        self.edits.push((at, at, block));
        self.found = true;
    }
}

/// Where the line holding byte `at` of `text` starts.
fn line_start(text: &str, at: usize) -> usize {
    text[..at].rfind('\n').map_or(at, |n| n + 1)
}

/// `text` with the (start, end, replacement) `edits`, in order, applied.
fn splice(text: &str, edits: Vec<(usize, usize, String)>) -> String {
    let mut out = String::with_capacity(text.len() + 512);
    let mut at = 0;
    for (start, end, replacement) in edits {
        out.push_str(&text[at..start]);
        out.push_str(&replacement);
        at = end;
    }
    out.push_str(&text[at..]);
    out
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

fn info_block(mime: &str, app: &str, exec: &str, stamp: &str) -> String {
    format!(
        "    <info>\n      <metadata owner=\"http://freedesktop.org\">\n        <mime:mime-type type=\"{}\"/>\n        \
         <bookmark:applications>\n{}        </bookmark:applications>\n      </metadata>\n    </info>\n",
        escape(mime),
        application(app, exec, stamp, "          "),
    )
}
