// Text helpers of the xbel edits: line starts, splicing, retagging, blocks.

use super::*;

/// Where the line holding byte `at` of `text` starts.
pub(super) fn line_start(text: &str, at: usize) -> usize {
    text[..at].rfind('\n').map_or(at, |n| n + 1)
}

/// `text` with the (start, end, replacement) `edits`, in order, applied.
pub(super) fn splice(text: &str, edits: Vec<(usize, usize, String)>) -> String {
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
pub(super) fn retag(tag: &BytesStart, set: &[(&str, &str)], empty: bool) -> String {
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

pub(super) fn application(app: &str, exec: &str, stamp: &str, indent: &str) -> String {
    format!(
        "{indent}<bookmark:application name=\"{}\" exec=\"{}\" modified=\"{stamp}\" count=\"1\"/>\n",
        escape(app),
        escape(format!("'{exec} %u'").as_str()),
    )
}

pub(super) fn info_block(mime: &str, app: &str, exec: &str, stamp: &str) -> String {
    format!(
        "    <info>\n      <metadata owner=\"http://freedesktop.org\">\n        <mime:mime-type type=\"{}\"/>\n        \
         <bookmark:applications>\n{}        </bookmark:applications>\n      </metadata>\n    </info>\n",
        escape(mime),
        application(app, exec, stamp, "          "),
    )
}
