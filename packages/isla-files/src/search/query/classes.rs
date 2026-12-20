// Match classes: literal, word boundary, fuzzy and span merging.

use super::*;

/// `query` as a substring of the name, classed exact, stem (the name
/// without its extension), prefix, word start or anywhere.
pub(super) fn literal(query: &[char], orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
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
pub(super) fn boundary(orig: &[char], at: usize) -> bool {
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
pub(super) fn fuzzy(query: &[char], orig: &[char], folded: &[char]) -> Option<(i64, Vec<[usize; 2]>)> {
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
pub(super) fn merge(mut spans: Vec<[usize; 2]>) -> Vec<[usize; 2]> {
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
