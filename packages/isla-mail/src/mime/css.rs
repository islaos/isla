//! CSS without remote loads, for messages shown without their images:
//! every `url()` that is not `data:` emptied, `image-set()` emptied,
//! `@import` disabled, and CSS escapes (which could spell any of these)
//! refused whole. Run on ammonia's output, so HTML entities are decoded.

use std::sync::atomic::{AtomicBool, Ordering};

/// `css` cleaned; None when it holds a backslash escape and must go
/// entirely. Sets `removed` when anything was taken out.
pub fn clean(css: &str, removed: &AtomicBool) -> Option<String> {
    if css.contains('\\') {
        removed.store(true, Ordering::Relaxed);
        return None;
    }
    let lower = css.to_ascii_lowercase();
    let mut out = String::with_capacity(css.len());
    let mut at = 0;
    while let Some((start, token)) = next(&lower, at) {
        out.push_str(&css[at..start]);
        let open = start + token.len();
        match token {
            "@import" => {
                out.push_str("@-import");
                removed.store(true, Ordering::Relaxed);
                at = open;
            }
            "url(" => {
                let end = close(&lower, open, false);
                let inner = lower[open..end].trim().trim_matches(['"', '\'']).trim();
                out.push_str(token);
                if inner.starts_with("data:") {
                    out.push_str(&css[open..end]);
                } else if !inner.is_empty() {
                    removed.store(true, Ordering::Relaxed);
                }
                at = end;
            }
            _ => {
                out.push_str(token);
                removed.store(true, Ordering::Relaxed);
                at = close(&lower, open, true);
            }
        }
    }
    out.push_str(&css[at..]);
    Some(out)
}

/// The first `url(`, `image-set(` or `@import` from `at`.
fn next(lower: &str, at: usize) -> Option<(usize, &'static str)> {
    ["url(", "image-set(", "@import"]
        .iter()
        .filter_map(|token| lower[at..].find(token).map(|i| (at + i, *token)))
        .min_by_key(|(i, _)| *i)
}

/// The index of the `)` closing a group opened before `from` (the end
/// when none): quotes skipped, nested groups counted when `nested`.
fn close(lower: &str, from: usize, nested: bool) -> usize {
    let (mut depth, mut quote) = (0usize, None);
    for (i, c) in lower[from..].char_indices() {
        match (quote, c) {
            (Some(q), c) if c == q => quote = None,
            (Some(_), _) => {}
            (None, '"' | '\'') => quote = Some(c),
            (None, '(') if nested => depth += 1,
            (None, ')') if depth == 0 => return from + i,
            (None, ')') => depth -= 1,
            _ => {}
        }
    }
    lower.len()
}

/// The contents of every `<style>` element of serialized HTML cleaned.
pub fn clean_style_elements(html: &str, removed: &AtomicBool) -> String {
    let lower = html.to_ascii_lowercase();
    let mut out = String::with_capacity(html.len());
    let mut at = 0;
    while let Some(found) = lower[at..].find("<style") {
        let Some(open) = lower[at + found..].find('>').map(|i| at + found + i + 1) else { break };
        let end = lower[open..].find("</style").map_or(html.len(), |i| open + i);
        out.push_str(&html[at..open]);
        out.push_str(&clean(&html[open..end], removed).unwrap_or_default());
        at = end;
    }
    out.push_str(&html[at..]);
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    fn run(css: &str) -> (Option<String>, bool) {
        let removed = AtomicBool::new(false);
        (clean(css, &removed), removed.into_inner())
    }

    #[test]
    fn remote_loads_go_and_data_stays() {
        let (css, removed) =
            run("a{background:URL( 'https://x.example/a.png' )} b{background:url(data:image/png;base64,AA)}");
        assert_eq!(css.unwrap(), "a{background:url()} b{background:url(data:image/png;base64,AA)}");
        assert!(removed);
        let (css, _) = run("p{background-image:-webkit-image-set(\"a.png\" 1x, url(b.png) 2x)}");
        assert_eq!(css.unwrap(), "p{background-image:-webkit-image-set()}");
        assert_eq!(
            run("@IMPORT 'https://x.example/s.css';").0.unwrap(),
            "@-import 'https://x.example/s.css';"
        );
        assert_eq!(run("color:red"), (Some("color:red".into()), false));
    }

    #[test]
    fn escapes_refuse_the_whole_value() {
        assert_eq!(run("background:\\75rl(https://x.example/a.png)"), (None, true));
    }
}
