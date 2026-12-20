//! `wallhavenSearch`'s arguments: validation and the query string sent to
//! the API (the NSFW bit only with a key, one resolution filter, the seed
//! only for random, the top range only for toplist).

mod query;
#[cfg(test)]
mod tests;
mod validate;

use serde_json::Value;

use crate::proto::Req;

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
