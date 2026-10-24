//! What polkit's message says the program wants to do: the message with
//! its "Authentication is required to" taken off (the agent registers with
//! the C locale, so polkitd's messages are English), for the island's
//! title "{program} wants to {what}"; a message in any other shape gives
//! nothing, and the island shows the message itself. Nothing is made up.
//! And the text rules: a process's strings made plain, store paths short.

const LEADS: [&str; 4] = [
    "Authentication is required to ",
    "Authentication is needed to ",
    "Authentication is required for ",
    "Authentication is needed for ",
];

/// What the message says the program wants to do, or None.
pub fn wants(message: &str) -> Option<String> {
    let message = message.trim();
    let rest = LEADS.iter().find_map(|lead| message.strip_prefix(lead))?;
    let rest = rest.trim_end_matches('.').trim();
    let plain = unquote(rest);
    (!plain.is_empty()).then_some(plain)
}

/// Drops the quotes polkit messages wrap names in: `name', 'name', "name".
fn unquote(text: &str) -> String {
    text.split(' ')
        .map(|word| {
            let open = word.starts_with(['`', '\'', '"']);
            let close = word.trim_end_matches([',', ';', ':']).ends_with(['\'', '"']);
            if open && close && word.len() > 1 {
                word.replacen(['`', '\'', '"'], "", 1).replacen(['\'', '"'], "", 1)
            } else {
                word.to_owned()
            }
        })
        .collect::<Vec<_>>()
        .join(" ")
}

/// The `wants` the island gets: the message's what, made plain; "" when
/// the message has another shape.
pub fn what(message: &str) -> String {
    wants(message).map(|w| plain(&w, 300)).unwrap_or_default()
}

/// Text a process chose (its name, its path, a unit's name in polkit's
/// message) made safe to show next to the dialog's own words: no control
/// characters, no bidi or other format characters that could reorder or
/// hide what is around them, no private use (the island's icon font), at
/// most `max` characters.
pub fn plain(text: &str, max: usize) -> String {
    let hidden = |c: char| {
        c.is_control()
            || matches!(c, '\u{00AD}' | '\u{061C}' | '\u{180E}' | '\u{FEFF}')
            || ('\u{200B}'..='\u{200F}').contains(&c)
            || ('\u{202A}'..='\u{202E}').contains(&c)
            || ('\u{2060}'..='\u{206F}').contains(&c)
            || ('\u{FFF9}'..='\u{FFFB}').contains(&c)
            || ('\u{E000}'..='\u{F8FF}').contains(&c)
            || ('\u{E0000}'..='\u{E007F}').contains(&c)
            || c >= '\u{F0000}'
    };
    text.chars().filter(|&c| !hidden(c)).take(max).collect()
}

/// A path as the Program row shows it: a Nix store path without its
/// `/nix/store/<hash>-` prefix (`coreutils-9.5/bin/coreutils`), so the
/// package and the file name fit; any other path as it is.
pub fn store_path(path: &str) -> &str {
    let Some(rest) = path.strip_prefix("/nix/store/") else { return path };
    match rest.split_once('-') {
        Some((hash, tail))
            if hash.len() == 32 && hash.bytes().all(|b| b.is_ascii_alphanumeric()) && !tail.is_empty() =>
        {
            tail
        }
        _ => path,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn store_paths_lose_their_hash() {
        let path = "/nix/store/lnirw7a51gnlhnrakivzg11vh4h5kszy-coreutils-full-9.11/bin/coreutils";
        assert_eq!(store_path(path), "coreutils-full-9.11/bin/coreutils");
        assert_eq!(
            store_path("/run/current-system/sw/bin/systemctl"),
            "/run/current-system/sw/bin/systemctl"
        );
        assert_eq!(store_path("/nix/store/short-x/bin/y"), "/nix/store/short-x/bin/y", "not a store hash");
        assert_eq!(store_path(""), "");
    }

    #[test]
    fn says_what_the_program_wants() {
        let systemd = "Authentication is required to restart 'bluetooth.service'.";
        assert_eq!(what(systemd), "restart bluetooth.service");
        let pkexec = "Authentication is needed to run `/run/current-system/sw/bin/true' as the super user";
        assert_eq!(what(pkexec), "run /run/current-system/sw/bin/true as the super user");
    }

    #[test]
    fn says_nothing_when_polkits_words_have_another_shape() {
        assert_eq!(what("Mount a filesystem"), "");
        assert_eq!(what("  "), "");
        assert_eq!(what("Authentication is required to ."), "");
    }

    #[test]
    fn leaves_apostrophes_inside_words() {
        assert_eq!(
            wants("Authentication is required to change the user's password").as_deref(),
            Some("change the user's password")
        );
        assert_eq!(wants("Authentication is required to set 'a b'").as_deref(), Some("set 'a b'"));
    }

    #[test]
    fn nothing_a_process_names_itself_can_reorder_or_hide_words() {
        assert_eq!(plain("evil\u{202E}txt.exe\u{200B}\n\u{F0142}", 64), "eviltxt.exe");
        assert_eq!(plain("Café 日本", 64), "Café 日本");
        assert_eq!(plain("abcdef", 3), "abc");
        assert_eq!(what("Authentication is required to stop 'a\u{2067}b'."), "stop ab");
    }
}
