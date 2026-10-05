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

/// `query` as a substring of the name, classed exact, stem (the name
/// without its extension), prefix, word start or anywhere.
fn literal(query: &[char], orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
    let (n, m) = (folded.len(), query.len());
    if m == 0 || m > n {
        return None;
    }
    if folded == query {
        return Some((EXACT, vec![[0, n]]));
    }
    if let Some(dot) = orig.iter().rposition(|&c| c == '.')
        && dot == m
        && folded[..dot] == *query
    {
        return Some((STEM, vec![[0, dot]]));
    }
    let mut best: Option<(i64, usize)> = None;
    for at in 0..=n - m {
        if folded[at..at + m] != *query {
            continue;
        }
        let class = if at == 0 {
            PREFIX
        } else if boundary(orig, at) {
            BOUNDARY
        } else {
            SUBSTRING
        };
        if best.is_none_or(|(score, _)| class > score) {
            best = Some((class, at));
        }
        if class >= BOUNDARY {
            break;
        }
    }
    best.map(|(score, at)| (score, vec![[at, at + m]]))
}

/// Whether a word starts at `at`: after a separator, at a lower to upper
/// case step (camelCase) or between letters and digits.
fn boundary(orig: &[char], at: usize) -> bool {
    if at == 0 {
        return true;
    }
    let (prev, cur) = (orig[at - 1], orig[at]);
    !prev.is_alphanumeric()
        || (prev.is_lowercase() && cur.is_uppercase())
        || (prev.is_numeric() != cur.is_numeric())
}

/// `query` as a subsequence of the name, in the tightest place it fits.
/// Only for queries of 3+ chars and spans up to 4x the query, else nearly
/// every long name would match. Scores below any substring match.
fn fuzzy(query: &[char], orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
    let m = query.len();
    if m < 3 || m > folded.len() {
        return None;
    }
    let mut best: Option<Vec<usize>> = None;
    for start in (0..folded.len()).filter(|&i| folded[i] == query[0]) {
        let mut positions = vec![start];
        let mut i = start + 1;
        for &c in &query[1..] {
            while i < folded.len() && folded[i] != c {
                i += 1;
            }
            if i == folded.len() {
                break;
            }
            positions.push(i);
            i += 1;
        }
        if positions.len() < m {
            // Later starts only have less room.
            break;
        }
        let span = positions[m - 1] - positions[0];
        if best.as_ref().is_none_or(|b| span < b[m - 1] - b[0]) {
            best = Some(positions);
        }
    }
    let positions = best?;
    if positions[m - 1] - positions[0] + 1 > 4 * m {
        return None;
    }
    let adjacent = positions.windows(2).filter(|w| w[1] == w[0] + 1).count() as i64;
    let starts = positions.iter().filter(|&&p| boundary(orig, p)).count() as i64;
    let score = (FUZZY_MIN + 10 * adjacent + 10 * starts).min(FUZZY_MAX);
    Some((score, merge(positions.iter().map(|&p| [p, p + 1]).collect())))
}

/// Sorted spans with overlapping and touching ones joined.
fn merge(mut spans: Vec<[usize; 2]>) -> Vec<[usize; 2]> {
    spans.sort_unstable();
    let mut out: Vec<[usize; 2]> = Vec::with_capacity(spans.len());
    for span in spans {
        match out.last_mut() {
            Some(last) if span[0] <= last[1] => last[1] = last[1].max(span[1]),
            _ => out.push(span),
        }
    }
    out
}
