//! Name matching: the folded query, its match classes (exact, stem, prefix,
//! word start, substring, fuzzy) and the matched char spans.

// Base scores of a name match. The bonuses (depth, recency, folders) add
// at most 115, less than the gap between two classes, so the class always
// decides first.
const EXACT: i64 = 1000;
pub(super) const STEM: i64 = 900;
pub(super) const PREFIX: i64 = 800;
pub(super) const BOUNDARY: i64 = 600;
const SUBSTRING: i64 = 400;
pub(super) const FUZZY_MIN: i64 = 150;
pub(super) const FUZZY_MAX: i64 = 300;

/// Lower case without accents, one char in, one char out, so offsets into
/// the folded name are offsets into the real one.
pub(super) fn fold(c: char) -> char {
    let c = if c.is_ascii() { c.to_ascii_lowercase() } else { c.to_lowercase().next().unwrap_or(c) };
    match c {
        'à' | 'á' | 'â' | 'ã' | 'ä' | 'å' | 'ā' | 'ă' | 'ą' => 'a',
        'ç' | 'ć' | 'č' => 'c',
        'ď' | 'đ' => 'd',
        'è' | 'é' | 'ê' | 'ë' | 'ē' | 'ė' | 'ę' | 'ě' => 'e',
        'ğ' => 'g',
        'ì' | 'í' | 'î' | 'ï' | 'ī' | 'į' | 'ı' => 'i',
        'ł' => 'l',
        'ñ' | 'ń' | 'ň' => 'n',
        'ò' | 'ó' | 'ô' | 'õ' | 'ö' | 'ø' | 'ō' | 'ő' => 'o',
        'ř' => 'r',
        'ś' | 'š' | 'ş' => 's',
        'ť' => 't',
        'ù' | 'ú' | 'û' | 'ü' | 'ū' | 'ů' | 'ű' | 'ų' => 'u',
        'ý' | 'ÿ' => 'y',
        'ź' | 'ż' | 'ž' => 'z',
        _ => c,
    }
}

/// A folded query: the whole of it and its whitespace separated tokens.
pub(super) struct NameQuery {
    whole: Vec<char>,
    tokens: Vec<Vec<char>>,
}

impl NameQuery {
    pub(super) fn new(query: &str) -> Option<NameQuery> {
        let tokens: Vec<Vec<char>> =
            query.split_whitespace().map(|t| t.chars().map(fold).collect()).collect();
        if tokens.is_empty() {
            return None;
        }
        let whole = tokens.join(&' ');
        Some(NameQuery { whole, tokens })
    }

    /// Base score and matched spans of a name (`orig` its chars, `folded`
    /// the same folded). The whole query as typed matches best; otherwise
    /// every token must appear, or a single token may match fuzzily.
    pub(super) fn score(&self, orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
        if let Some(found) = literal(&self.whole, orig, folded) {
            return Some(found);
        }
        if self.tokens.len() == 1 {
            return fuzzy(&self.tokens[0], orig, folded);
        }
        let mut total = 0;
        let mut ranges = Vec::new();
        for token in &self.tokens {
            let (score, spans) = literal(token, orig, folded)?;
            total += score;
            ranges.extend(spans);
        }
        Some((total / self.tokens.len() as i64 - 50, merge(ranges)))
    }
}

mod classes;
use classes::*;
