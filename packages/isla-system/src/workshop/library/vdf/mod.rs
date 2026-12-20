//! Valve's KeyValues text (libraryfolders.vdf): quoted and unquoted tokens,
//! `{}` nesting at most 16 deep, `//` comments, the `\\ \" \n \t`
//! escapes, at most 1 MiB. Malformed input is None, never a panic.

mod lexer;
#[cfg(test)]
mod tests;

use lexer::{Lexer, Token};

pub const MAX_SIZE: usize = 1024 * 1024;
pub const MAX_DEPTH: usize = 16;

#[derive(Debug, PartialEq)]
pub enum Node {
    Str(String),
    Map(Vec<(String, Node)>),
}

/// The document's top-level pairs.
pub fn parse(text: &[u8]) -> Option<Vec<(String, Node)>> {
    if text.len() > MAX_SIZE {
        return None;
    }
    let mut lexer = Lexer::new(text);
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
