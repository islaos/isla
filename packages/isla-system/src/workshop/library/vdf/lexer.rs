//! The KeyValues tokenizer: quoted and bare strings, braces, comments.

#[derive(Debug, PartialEq)]
pub(super) enum Token {
    Open,
    Close,
    Str(String),
}

pub(super) struct Lexer<'a> {
    text: &'a [u8],
    at: usize,
}

impl<'a> Lexer<'a> {
    pub(super) fn new(text: &'a [u8]) -> Self {
        Lexer { text, at: 0 }
    }
}

impl Lexer<'_> {
    /// The next token; Err on an unterminated string.
    pub(super) fn next(&mut self) -> Result<Option<Token>, ()> {
        loop {
            while self.text.get(self.at).is_some_and(u8::is_ascii_whitespace) {
                self.at += 1;
            }
            if self.text[self.at..].starts_with(b"//") {
                while self.text.get(self.at).is_some_and(|&b| b != b'\n') {
                    self.at += 1;
                }
                continue;
            }
            let Some(&b) = self.text.get(self.at) else { return Ok(None) };
            self.at += 1;
            return match b {
                b'{' => Ok(Some(Token::Open)),
                b'}' => Ok(Some(Token::Close)),
                b'"' => self.quoted().map(|text| Some(Token::Str(text))),
                _ => Ok(Some(Token::Str(self.bare()))),
            };
        }
    }

    fn quoted(&mut self) -> Result<String, ()> {
        let mut out = Vec::new();
        loop {
            let b = *self.text.get(self.at).ok_or(())?;
            self.at += 1;
            match b {
                b'"' => return Ok(String::from_utf8_lossy(&out).into_owned()),
                b'\\' => {
                    let escaped = *self.text.get(self.at).ok_or(())?;
                    self.at += 1;
                    match escaped {
                        b'\\' | b'"' => out.push(escaped),
                        b'n' => out.push(b'\n'),
                        b't' => out.push(b'\t'),
                        other => out.extend([b'\\', other]),
                    }
                }
                _ => out.push(b),
            }
        }
    }

    /// An unquoted token: up to whitespace, a brace or a quote.
    fn bare(&mut self) -> String {
        let start = self.at - 1;
        while self.text.get(self.at).is_some_and(|b| !b.is_ascii_whitespace() && !b"{}\"".contains(b)) {
            self.at += 1;
        }
        String::from_utf8_lossy(&self.text[start..self.at]).into_owned()
    }
}
