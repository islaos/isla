//! `wallhavenSearch`'s arguments: validation and the query string sent to
//! the API (the NSFW bit only with a key, one resolution filter, the seed
//! only for random, the top range only for toplist).

use serde_json::Value;

use super::url::encode;
use crate::proto::Req;

const SORTINGS: [&str; 7] = ["relevance", "random", "date_added", "views", "favorites", "toplist", "hot"];
const RANGES: [&str; 7] = ["1d", "3d", "1w", "1M", "3M", "6M", "1y"];

#[derive(Debug)]
pub struct Search {
    pub q: String,
    pub sorting: String,
    pub order: String,
    pub categories: String,
    pub purity: String,
    pub atleast: String,
    pub resolutions: String,
    pub ratios: String,
    pub top_range: String,
    pub seed: String,
    pub page: u64,
}

/// A string argument: absent or null is `default`, a non-string is invalid.
fn text(req: &Req, key: &str, default: &str) -> Result<String, String> {
    match req.get(key) {
        None => Ok(default.to_string()),
        Some(Value::String(value)) if value.is_empty() => Ok(default.to_string()),
        Some(Value::String(value)) => Ok(value.clone()),
        Some(_) => Err(format!("{key} is not a string")),
    }
}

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

pub fn parse(req: &Req) -> Result<Search, String> {
    let page = match req.get("page") {
        None => 1,
        Some(value) => value.as_u64().filter(|page| (1..=9999).contains(page)).ok_or("bad page")?,
    };
    let search = Search {
        q: text(req, "q", "")?,
        sorting: text(req, "sorting", "date_added")?,
        order: text(req, "order", "desc")?,
        categories: text(req, "categories", "111")?,
        purity: text(req, "purity", "100")?,
        atleast: text(req, "atleast", "")?,
        resolutions: text(req, "resolutions", "")?,
        ratios: text(req, "ratios", "")?,
        top_range: text(req, "topRange", "")?,
        seed: text(req, "seed", "")?,
        page,
    };
    search.validate()?;
    Ok(search)
}

impl Search {
    fn validate(&self) -> Result<(), String> {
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

    /// The purity sent: the NSFW bit cleared without a key, "100" when
    /// that leaves nothing.
    fn purity(&self, keyed: bool) -> String {
        if keyed {
            return self.purity.clone();
        }
        let cleared = format!("{}0", &self.purity[..2]);
        if cleared == "000" { "100".to_string() } else { cleared }
    }

    pub fn query(&self, keyed: bool) -> String {
        let mut query = Vec::new();
        if !self.q.is_empty() {
            query.push(format!("q={}", encode(&self.q)));
        }
        query.push(format!("categories={}", self.categories));
        query.push(format!("purity={}", self.purity(keyed)));
        query.push(format!("sorting={}", self.sorting));
        query.push(format!("order={}", self.order));
        if self.sorting == "toplist" && !self.top_range.is_empty() {
            query.push(format!("topRange={}", self.top_range));
        }
        if !self.resolutions.is_empty() {
            query.push(format!("resolutions={}", self.resolutions));
        } else if !self.atleast.is_empty() {
            query.push(format!("atleast={}", self.atleast));
        }
        if !self.ratios.is_empty() {
            query.push(format!("ratios={}", self.ratios));
        }
        if self.sorting == "random" && !self.seed.is_empty() {
            query.push(format!("seed={}", self.seed));
        }
        query.push(format!("page={}", self.page));
        query.join("&")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn search(line: &str) -> Result<Search, String> {
        parse(&Req::parse(line).unwrap())
    }

    #[test]
    fn defaults_when_absent() {
        let s = search(r#"{"cmd":"wallhavenSearch"}"#).unwrap();
        assert_eq!(s.query(false), "categories=111&purity=100&sorting=date_added&order=desc&page=1");
    }

    #[test]
    fn refuses_bad_arguments() {
        for bad in [
            r#""sorting":"best""#,
            r#""order":"up""#,
            r#""categories":"000""#,
            r#""purity":"1011""#,
            r#""purity":"1a0""#,
            r#""atleast":"1920""#,
            r#""atleast":"1x1080""#,
            r#""resolutions":"1920x1080,""#,
            r#""ratios":"16x9,wide""#,
            r#""ratios":"169x9""#,
            r#""topRange":"2w""#,
            r#""seed":"abc""#,
            r#""seed":"abc-12""#,
            r#""page":0"#,
            r#""page":10000"#,
            r#""page":"2""#,
            r#""q":5"#,
        ] {
            assert!(search(&format!(r#"{{"cmd":"wallhavenSearch",{bad}}}"#)).is_err(), "{bad}");
        }
        let long = "a".repeat(201);
        assert!(search(&format!(r#"{{"cmd":"wallhavenSearch","q":"{long}"}}"#)).is_err());
    }

    #[test]
    fn the_nsfw_bit_needs_a_key() {
        let s = search(r#"{"cmd":"wallhavenSearch","purity":"111"}"#).unwrap();
        assert!(s.query(false).contains("purity=110"));
        assert!(s.query(true).contains("purity=111"));
        let only = search(r#"{"cmd":"wallhavenSearch","purity":"001"}"#).unwrap();
        assert!(only.query(false).contains("purity=100"));
        assert!(only.query(true).contains("purity=001"));
    }

    #[test]
    fn resolutions_win_over_atleast() {
        let both = r#"{"cmd":"wallhavenSearch","atleast":"2560x1440","resolutions":"1920x1080,3840x2160"}"#;
        let query = search(both).unwrap().query(false);
        assert!(query.contains("resolutions=1920x1080,3840x2160"));
        assert!(!query.contains("atleast"));
        let query = search(r#"{"cmd":"wallhavenSearch","atleast":"2560x1440"}"#).unwrap().query(false);
        assert!(query.contains("atleast=2560x1440"));
    }

    #[test]
    fn seed_only_with_random_and_range_only_with_toplist() {
        let line = r#"{"cmd":"wallhavenSearch","sorting":"views","seed":"AbC123","topRange":"1M"}"#;
        let query = search(line).unwrap().query(false);
        assert!(!query.contains("seed") && !query.contains("topRange"));
        let line = r#"{"cmd":"wallhavenSearch","sorting":"random","seed":"AbC123","page":2}"#;
        assert!(search(line).unwrap().query(false).ends_with("seed=AbC123&page=2"));
        let line = r#"{"cmd":"wallhavenSearch","sorting":"toplist","topRange":"1M"}"#;
        assert!(search(line).unwrap().query(false).contains("topRange=1M"));
    }

    #[test]
    fn the_query_is_encoded() {
        let s = search(r#"{"cmd":"wallhavenSearch","q":"ocean &page=9","ratios":"16x9,portrait"}"#).unwrap();
        assert!(s.query(false).starts_with("q=ocean%20%26page%3D9&"));
        assert!(s.query(false).contains("ratios=16x9,portrait"));
    }
}
