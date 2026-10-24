//! What polkit's helper says, one line at a time, as libpolkit-agent-1
//! reads it (polkitagentsession.c): a PAM prompt, a PAM message, SUCCESS or
//! FAILURE, each line C-escaped (`g_strescape`). Lines are bounded: a
//! longer one, or bytes that end without a newline, break the session.

use std::io::{BufRead, Read};

/// The longest line read from the helper, newline included. PAM messages
/// are at most 512 bytes (PAM_MAX_MSG_SIZE); escaping can quadruple them.
pub const MAX_LINE: u64 = 4096;

#[derive(Debug, PartialEq, Eq)]
pub enum Line {
    /// PAM asks for a response (`echo`: it may be shown as typed).
    Prompt {
        text: String,
        echo: bool,
    },
    /// PAM_ERROR_MSG.
    Error(String),
    /// PAM_TEXT_INFO.
    Info(String),
    Success,
    Failure,
    /// The helper closed, sent a line too long, or one nobody knows.
    Broken,
}

/// The next line from `reader`, or Broken at its end or past `MAX_LINE`.
pub fn next(reader: &mut impl BufRead) -> Line {
    let mut raw = Vec::new();
    match reader.by_ref().take(MAX_LINE).read_until(b'\n', &mut raw) {
        Ok(_) if raw.last() == Some(&b'\n') => {
            raw.pop();
            parse(&String::from_utf8_lossy(&raw))
        }
        _ => Line::Broken,
    }
}

pub fn parse(line: &str) -> Line {
    let text = unescape(line);
    let after = |prefix: &str| text.strip_prefix(prefix).map(str::to_owned);
    if let Some(s) = after("PAM_PROMPT_ECHO_OFF ") {
        Line::Prompt { text: s, echo: false }
    } else if let Some(s) = after("PAM_PROMPT_ECHO_ON ") {
        Line::Prompt { text: s, echo: true }
    } else if let Some(s) = after("PAM_ERROR_MSG ") {
        Line::Error(s)
    } else if let Some(s) = after("PAM_TEXT_INFO ") {
        Line::Info(s)
    } else if text.starts_with("SUCCESS") {
        Line::Success
    } else if text.starts_with("FAILURE") {
        Line::Failure
    } else {
        Line::Broken
    }
}

/// `g_strcompress`: `\b \f \n \r \t \v \\ \"`, octal `\NNN`; any other
/// escaped character stands for itself.
pub fn unescape(s: &str) -> String {
    let mut out: Vec<u8> = Vec::with_capacity(s.len());
    let bytes = s.as_bytes();
    let mut i = 0;
    while i < bytes.len() {
        if bytes[i] != b'\\' || i + 1 == bytes.len() {
            out.push(bytes[i]);
            i += 1;
            continue;
        }
        i += 1;
        let digits = bytes[i..].iter().take(3).take_while(|b| (b'0'..=b'7').contains(b)).count();
        if digits > 0 {
            let value = bytes[i..i + digits].iter().fold(0u32, |v, b| v * 8 + u32::from(b - b'0'));
            out.push(u8::try_from(value & 0xff).unwrap_or(b'?'));
            i += digits;
            continue;
        }
        out.push(match bytes[i] {
            b'b' => 0x08,
            b'f' => 0x0c,
            b'n' => b'\n',
            b'r' => b'\r',
            b't' => b'\t',
            b'v' => 0x0b,
            other => other,
        });
        i += 1;
    }
    String::from_utf8_lossy(&out).into_owned()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_the_helpers_words() {
        assert_eq!(
            parse("PAM_PROMPT_ECHO_OFF Password: "),
            Line::Prompt { text: "Password: ".into(), echo: false }
        );
        assert_eq!(parse("PAM_PROMPT_ECHO_ON Code: "), Line::Prompt { text: "Code: ".into(), echo: true });
        assert_eq!(parse("PAM_ERROR_MSG Account locked"), Line::Error("Account locked".into()));
        assert_eq!(parse("PAM_TEXT_INFO Touch the key"), Line::Info("Touch the key".into()));
        assert_eq!(parse("SUCCESS"), Line::Success);
        assert_eq!(parse("FAILURE"), Line::Failure);
        assert_eq!(parse("PAM_PROMPT_ECHO_OFF"), Line::Broken, "no space, no prompt");
        assert_eq!(parse("hello"), Line::Broken);
    }

    #[test]
    fn unescapes_as_glib_does() {
        assert_eq!(unescape(r#"Caf\303\251 \"x\"\tok\\"#), "Café \"x\"\tok\\");
        assert_eq!(unescape(r"a\nb"), "a\nb");
        assert_eq!(unescape(r"trailing\"), "trailing\\");
        assert_eq!(unescape(r"\q"), "q");
    }

    #[test]
    fn a_line_must_end_and_stay_short() {
        let mut ok = &b"SUCCESS\n"[..];
        assert_eq!(next(&mut ok), Line::Success);
        let mut cut = &b"SUCCESS"[..];
        assert_eq!(next(&mut cut), Line::Broken, "no newline: the helper died mid-line");
        let long = format!("PAM_TEXT_INFO {}\n", "x".repeat(5000));
        assert_eq!(next(&mut long.as_bytes()), Line::Broken);
        let mut empty = &b""[..];
        assert_eq!(next(&mut empty), Line::Broken);
    }
}
