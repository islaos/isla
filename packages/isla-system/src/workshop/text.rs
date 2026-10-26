//! Text from Steam and from project.json made safe to show: control and
//! bidi characters dropped, trimmed, cut to a number of characters.

/// The bidi controls: ALM, LRM, RLM, the embeddings and overrides, the
/// isolates.
fn bidi(c: char) -> bool {
    matches!(c, '\u{061C}' | '\u{200E}' | '\u{200F}' | '\u{202A}'..='\u{202E}' | '\u{2066}'..='\u{2069}')
}

/// `text` without control or bidi characters, trimmed, at most `max` chars.
pub fn clean(text: &str, max: usize) -> String {
    let kept: String = text.chars().filter(|&c| !c.is_control() && !bidi(c)).collect();
    kept.trim().chars().take(max).collect::<String>().trim_end().to_string()
}

/// At most 16 tags of at most 40 chars, empty ones dropped.
pub fn tags<'a>(tags: impl Iterator<Item = &'a str>) -> Vec<String> {
    tags.map(|tag| clean(tag, 40)).filter(|tag| !tag.is_empty()).take(16).collect()
}

/// A Workshop id: 1 to 20 digits.
pub fn valid_id(id: &str) -> bool {
    (1..=20).contains(&id.len()) && id.bytes().all(|b| b.is_ascii_digit())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn drops_control_and_bidi_characters() {
        assert_eq!(clean("Rainy\u{202E}gnp.exe\u{0007} window\n", 120), "Rainygnp.exe window");
        assert_eq!(clean("\u{2066}a\u{2069}\u{200F}b\u{061C}", 120), "ab");
        assert_eq!(clean("  spaced  ", 120), "spaced");
        assert_eq!(clean("ééééé", 3), "ééé");
        assert_eq!(clean("ab cd", 3), "ab");
    }

    #[test]
    fn caps_the_tags() {
        let many: Vec<String> = (0..30).map(|n| format!("t{n}")).collect();
        assert_eq!(tags(many.iter().map(String::as_str)).len(), 16);
        let long = "x".repeat(50);
        assert_eq!(tags([long.as_str(), "", "\u{0001}"].into_iter()), ["x".repeat(40)]);
    }

    #[test]
    fn ids_are_digits() {
        assert!(valid_id("2183485629"));
        assert!(valid_id("12345678901234567890"));
        assert!(!valid_id("123456789012345678901"));
        assert!(!valid_id(""));
        assert!(!valid_id("12a"));
        assert!(!valid_id("../1"));
    }
}
