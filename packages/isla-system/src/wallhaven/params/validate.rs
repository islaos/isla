//! The checks on `wallhavenSearch`'s arguments.

use super::Search;

const SORTINGS: [&str; 7] = ["relevance", "random", "date_added", "views", "favorites", "toplist", "hot"];
const RANGES: [&str; 7] = ["1d", "3d", "1w", "1M", "3M", "6M", "1y"];

fn check(ok: bool, key: &str) -> Result<(), String> {
    if ok { Ok(()) } else { Err(format!("bad {key}")) }
}

/// ^\d{lo,hi}x\d{lo,hi}$.
fn dims(text: &str, lo: usize, hi: usize) -> bool {
    let digits = |part: &str| (lo..=hi).contains(&part.len()) && part.bytes().all(|b| b.is_ascii_digit());
    text.split_once('x').is_some_and(|(w, h)| digits(w) && digits(h))
}

/// ^[01]{3}$, not "000".
fn bits(text: &str) -> bool {
    text.len() == 3 && text.bytes().all(|b| b == b'0' || b == b'1') && text != "000"
}

/// "" or a comma list whose every item passes.
fn list(text: &str, item: impl Fn(&str) -> bool) -> bool {
    text.is_empty() || text.split(',').all(item)
}

impl Search {
    pub(super) fn validate(&self) -> Result<(), String> {
        check(self.q.chars().count() <= 200, "q")?;
        check(SORTINGS.contains(&self.sorting.as_str()), "sorting")?;
        check(self.order == "desc" || self.order == "asc", "order")?;
        check(bits(&self.categories), "categories")?;
        check(bits(&self.purity), "purity")?;
        self.validate_filters()
    }

    fn validate_filters(&self) -> Result<(), String> {
        check(self.atleast.is_empty() || dims(&self.atleast, 2, 5), "atleast")?;
        check(list(&self.resolutions, |r| dims(r, 2, 5)), "resolutions")?;
        let ratio = |r: &str| r == "landscape" || r == "portrait" || dims(r, 1, 2);
        check(list(&self.ratios, ratio), "ratios")?;
        check(self.top_range.is_empty() || RANGES.contains(&self.top_range.as_str()), "topRange")?;
        let seed_ok = self.seed.len() == 6 && self.seed.bytes().all(|b| b.is_ascii_alphanumeric());
        check(self.seed.is_empty() || seed_ok, "seed")
    }
}
