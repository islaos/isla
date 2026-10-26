//! Valve's KeyValues text (libraryfolders.vdf): quoted and unquoted tokens,
//! `{}` nesting at most 16 deep, `//` comments, the `\\ \" \n \t`
//! escapes, at most 1 MiB. Malformed input is None, never a panic.

pub const MAX_SIZE: usize = 1024 * 1024;
pub const MAX_DEPTH: usize = 16;

#[derive(Debug, PartialEq)]
pub enum Node {
    Str(String),
    Map(Vec<(String, Node)>),
}

#[derive(Debug, PartialEq)]
enum Token {
    Open,
    Close,
    Str(String),
}

struct Lexer<'a> {
    text: &'a [u8],
    at: usize,
}

impl Lexer<'_> {
    /// The next token; Err on an unterminated string.
    fn next(&mut self) -> Result<Option<Token>, ()> {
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

/// The document's top-level pairs.
pub fn parse(text: &[u8]) -> Option<Vec<(String, Node)>> {
    if text.len() > MAX_SIZE {
        return None;
    }
    let mut lexer = Lexer { text, at: 0 };
    pairs(&mut lexer, 0)
}

/// Pairs up to the `}` closing this level (depth > 0) or the end (depth 0).
fn pairs(lexer: &mut Lexer, depth: usize) -> Option<Vec<(String, Node)>> {
    let mut out = Vec::new();
    loop {
        let key = match lexer.next().ok()? {
            None if depth == 0 => return Some(out),
            Some(Token::Close) if depth > 0 => return Some(out),
            Some(Token::Str(key)) => key,
            _ => return None,
        };
        let value = match lexer.next().ok()?? {
            Token::Str(value) => Node::Str(value),
            Token::Open if depth < MAX_DEPTH => Node::Map(pairs(lexer, depth + 1)?),
            _ => return None,
        };
        out.push((key, value));
    }
}

/// The value of `key` (case-insensitive), the first one.
pub fn get<'a>(pairs: &'a [(String, Node)], key: &str) -> Option<&'a Node> {
    pairs.iter().find(|(name, _)| name.eq_ignore_ascii_case(key)).map(|(_, node)| node)
}

/// The deepest nesting of a parsed document (for the tests' caps).
#[cfg(test)]
pub fn depth(pairs: &[(String, Node)]) -> usize {
    let child = |node: &Node| match node {
        Node::Map(inner) => 1 + depth(inner),
        Node::Str(_) => 0,
    };
    pairs.iter().map(|(_, node)| child(node)).max().unwrap_or(0)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn s(text: &str) -> Node {
        Node::Str(text.into())
    }

    #[test]
    fn reads_tokens_comments_and_escapes() {
        let text = b"// head\n\"a\" \"x\\\\y\\\"z\\n\\t\\q\"  bare value\n\"m\" { // c\n k {} }";
        let doc = parse(text).unwrap();
        assert_eq!(doc[0], ("a".into(), s("x\\y\"z\n\t\\q")));
        assert_eq!(doc[1], ("bare".into(), s("value")));
        assert_eq!(doc[2], ("m".into(), Node::Map(vec![("k".into(), Node::Map(vec![]))])));
        assert_eq!(get(&doc, "M"), Some(&doc[2].1));
    }

    #[test]
    fn refuses_malformed_input() {
        for bad in
            ["\"a\"", "\"a\" {", "\"a\" }", "}", "{ }", "\"a\" \"b", "\"a\" \"b\\", "a {\"b\" \"c\"} }"]
        {
            assert_eq!(parse(bad.as_bytes()), None, "{bad}");
        }
        assert_eq!(parse(b""), Some(vec![]));
        assert_eq!(parse(b"// only a comment"), Some(vec![]));
    }

    #[test]
    fn caps_depth_and_size() {
        let nest = |n: usize| format!("{}{}", "a {".repeat(n), "}".repeat(n));
        assert_eq!(depth(&parse(nest(16).as_bytes()).unwrap()), 16);
        assert_eq!(parse(nest(17).as_bytes()), None);
        assert_eq!(parse(nest(100_000).as_bytes()), None, "no stack overflow");
        let big = format!("\"a\" \"{}\"", "x".repeat(MAX_SIZE));
        assert_eq!(parse(big.as_bytes()), None);
    }
}
