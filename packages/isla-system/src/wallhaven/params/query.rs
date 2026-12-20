//! The query string sent to the Wallhaven API.

use super::Search;
use crate::wallhaven::url::encode;

impl Search {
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
