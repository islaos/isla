//! A message's HTML made safe to show (PROTOCOL.md, "HTML"): ammonia
//! removes scripts, handlers, forms and frames; `cid:` images become
//! `data:` URIs; remote images and CSS loads go unless asked for (css).

use std::collections::{HashMap, HashSet};
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, Ordering};

use ammonia::{Builder, UrlRelative};

use super::css;

/// Tags kept beyond ammonia's defaults: the old layout markup mail uses.
const TAGS: &[&str] = &["center", "font", "style"];
const ATTRIBUTES: &[&str] =
    &["style", "class", "align", "valign", "width", "height", "bgcolor", "color", "border", "dir"];

/// `html` sanitized, and whether remote images were removed. `cids` maps
/// a Content-ID (without `<>`) to its `data:` URI.
pub fn sanitize(html: &str, images: bool, cids: &HashMap<String, String>) -> (String, bool) {
    let removed = Arc::new(AtomicBool::new(false));
    let mut builder = Builder::default();
    builder
        .add_tags(TAGS)
        .rm_clean_content_tags(&["style"])
        .add_generic_attributes(ATTRIBUTES)
        .add_tag_attributes("font", &["face", "size"])
        .add_tag_attributes("table", &["cellpadding", "cellspacing"])
        .url_schemes(HashSet::from(["http", "https", "mailto", "cid", "data"]))
        .url_relative(UrlRelative::Deny);
    let (cids, flag) = (cids.clone(), removed.clone());
    builder.attribute_filter(move |element, attribute, value| {
        filter(element, attribute, value, images, &cids, &flag)
    });
    let clean = builder.clean(html).to_string();
    // After ammonia, so the CSS is what the view will read.
    let clean = if images { clean } else { css::clean_style_elements(&clean, &removed) };
    (clean, removed.load(Ordering::Relaxed))
}

/// An attribute that survived ammonia's lists, checked once more: image
/// sources by scheme, `data:` only for images.
fn filter<'a>(
    element: &str,
    attribute: &str,
    value: &'a str,
    images: bool,
    cids: &HashMap<String, String>,
    removed: &AtomicBool,
) -> Option<std::borrow::Cow<'a, str>> {
    let lower = value.trim_start().to_ascii_lowercase();
    if element == "img" && attribute == "src" {
        if lower.starts_with("cid:") {
            let id = value.trim_start()[4..].trim_matches(['<', '>']);
            return cids.get(id).map(|uri| uri.clone().into());
        }
        if lower.starts_with("data:") {
            return lower.starts_with("data:image/").then_some(value.into());
        }
        if !images {
            removed.store(true, Ordering::Relaxed);
            return None;
        }
        return Some(value.into());
    }
    if lower.starts_with("data:") || lower.starts_with("cid:") {
        return None;
    }
    if attribute == "style" && !images {
        return css::clean(value, removed).map(Into::into);
    }
    Some(value.into())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn clean(html: &str, images: bool) -> (String, bool) {
        let cids = HashMap::from([("logo@x".to_owned(), "data:image/png;base64,AAAA".to_owned())]);
        sanitize(html, images, &cids)
    }

    #[test]
    fn scripts_handlers_and_forms_go() {
        let (html, _) = clean(
            "<p onclick=\"x()\">Hi</p><script>alert(1)</script><form><input></form><iframe></iframe>",
            false,
        );
        assert_eq!(html, "<p>Hi</p>");
    }

    #[test]
    fn remote_images_go_unless_asked() {
        let source = "<img src=\"https://t.example/p.gif\" alt=\"x\"><a href=\"https://a.example\">a</a>";
        let (html, removed) = clean(source, false);
        assert!(removed);
        assert!(!html.contains("t.example"));
        assert!(html.contains("href=\"https://a.example\""));
        let (html, removed) = clean(source, true);
        assert!(!removed);
        assert!(html.contains("src=\"https://t.example/p.gif\""));
    }

    #[test]
    fn cid_images_are_inlined() {
        let (html, removed) = clean("<img src=\"cid:logo@x\"><img src=\"cid:missing\">", false);
        assert!(!removed);
        assert!(html.contains("src=\"data:image/png;base64,AAAA\""));
        assert!(!html.contains("cid:"));
    }

    #[test]
    fn css_urls_and_data_links_go() {
        let source = "<style>@import 'https://f.example/a.css'; p{background:url('https://b.example/x.png')}</style>\
             <div style=\"background: url(http://b.example/y.png)\">t</div><a href=\"data:text/html,x\">d</a>";
        let (html, removed) = clean(source, false);
        assert!(removed);
        assert!(!html.contains("b.example"), "{html}");
        assert!(!html.contains("data:text"));
        assert!(html.contains("<style>"));
    }

    #[test]
    fn css_tricks_are_caught_after_entities_decode() {
        let source = "<div style=\"background:&#117;rl(https://e.example/a.png)\">a</div>\
             <div style=\"background:\\75rl(https://e.example/b.png)\">b</div>\
             <p style=\"background-image:image-set('https://e.example/c.png' 1x)\">c</p>\
             <style>@ImPoRt url(https://e.example/d.css);</style>";
        let (html, removed) = clean(source, false);
        assert!(removed);
        assert!(
            !html.contains("e.example/a") && !html.contains("e.example/b") && !html.contains("e.example/c"),
            "{html}"
        );
        assert!(!html.to_ascii_lowercase().contains("@import"), "{html}");
        let (html, removed) = clean(source, true);
        assert!(!removed && html.contains("e.example/a.png"));
    }
}
