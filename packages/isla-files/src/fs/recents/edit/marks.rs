// The Editor's edits for one bookmark: marking, adding and closing.

use super::*;

impl Editor<'_> {
    pub(super) fn mark_used(&mut self, tag: &BytesStart, start: usize, end: usize) {
        self.in_match = true;
        self.found = true;
        self.edits.push((start, end, self.used_now(tag)));
    }

    /// A bare bookmark: give it the full GTK body.
    pub(super) fn fill_bare(&mut self, tag: &BytesStart, start: usize, end: usize) {
        self.found = true;
        let open = self.used_now(tag);
        self.edits.push((start, end, format!("{open}\n{}  </bookmark>", self.info())));
    }

    pub(super) fn bump_app(&mut self, tag: &BytesStart, start: usize, end: usize) {
        if attr(tag, b"name").as_deref() != Some(self.app) {
            return;
        }
        let count = attr(tag, b"count").and_then(|c| c.parse::<u64>().ok()).unwrap_or(0) + 1;
        let count = count.to_string();
        self.edits.push((start, end, retag(tag, &[("modified", self.stamp), ("count", &count)], true)));
        self.app_done = true;
    }

    pub(super) fn close(&mut self, name: &[u8], start: usize) {
        match name {
            b"bookmark" => self.in_match = false,
            b"bookmark:applications" if self.in_match && !self.app_done => self.add_app(start),
            b"xbel" if !self.found => self.add_new(start),
            _ => {}
        }
    }

    /// `app` joins the applications that closes at `start`.
    pub(super) fn add_app(&mut self, start: usize) {
        let line_start = line_start(self.text, start);
        let indent = &self.text[line_start..start];
        let indent = if indent.trim().is_empty() { format!("{indent}  ") } else { "          ".into() };
        self.edits.push((line_start, line_start, application(self.app, self.exec, self.stamp, &indent)));
        self.app_done = true;
    }

    /// A new bookmark before the `</xbel>` at `start`.
    pub(super) fn add_new(&mut self, start: usize) {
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
