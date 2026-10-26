//! `workshopSearch`'s arguments and the QueryFiles URL they make: Wallpaper
//! Engine's videos rated Everyone, the other types and ratings excluded.

use serde_json::Value;

use super::url::API_HOST;
use crate::proto::Req;
use crate::web::encode;

pub const PER_PAGE: u64 = 24;
pub const MAX_PAGE: u64 = 400;
pub const APPID: &str = "431960";

/// `[` and `]` percent-encoded, so curl never globs them.
const TAGS: &str = "requiredtags%5B0%5D=Video&requiredtags%5B1%5D=Everyone&match_all_tags=true\
    &excludedtags%5B0%5D=Scene&excludedtags%5B1%5D=Web&excludedtags%5B2%5D=Application\
    &excludedtags%5B3%5D=Questionable&excludedtags%5B4%5D=Mature&return_tags=true";

#[derive(Debug)]
pub struct Search {
    pub q: String,
    pub sort: String,
    pub page: u64,
}

pub fn parse(req: &Req) -> Result<Search, String> {
    let q = match req.get("q") {
        None => String::new(),
        Some(Value::String(q)) if q.chars().count() <= 200 => q.clone(),
        Some(_) => return Err("bad q".into()),
    };
    let sort = match req.get("sort") {
        None => "trend".to_string(),
        Some(Value::String(sort)) if sort.is_empty() => "trend".to_string(),
        Some(Value::String(sort)) if ["trend", "popular", "recent"].contains(&sort.as_str()) => sort.clone(),
        Some(_) => return Err("bad sort".into()),
    };
    let page = match req.get("page") {
        None => 1,
        Some(value) => value.as_u64().filter(|page| (1..=MAX_PAGE).contains(page)).ok_or("bad page")?,
    };
    Ok(Search { q, sort, page })
}

impl Search {
    /// The API URL with `key` in its query: for curl's stdin only.
    pub fn url(&self, scheme: &str, key: &str) -> String {
        let (query_type, days) = match self.sort.as_str() {
            "popular" => (9, ""),
            "recent" => (1, ""),
            _ => (3, "&days=7"),
        };
        format!(
            "{scheme}://{API_HOST}/IPublishedFileService/QueryFiles/v1/?key={key}&query_type={query_type}\
             &page={}&numperpage={PER_PAGE}&appid={APPID}&creator_appid={APPID}&{TAGS}&search_text={}{days}",
            self.page,
            encode(&self.q)
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn search(line: &str) -> Result<Search, String> {
        parse(&Req::parse(line).unwrap())
    }

    #[test]
    fn defaults_and_the_url() {
        let s = search(r#"{"cmd":"workshopSearch"}"#).unwrap();
        let url = s.url("https", "KEY");
        assert_eq!(
            url,
            "https://api.steampowered.com/IPublishedFileService/QueryFiles/v1/?key=KEY&query_type=3&page=1\
             &numperpage=24&appid=431960&creator_appid=431960&requiredtags%5B0%5D=Video\
             &requiredtags%5B1%5D=Everyone&match_all_tags=true&excludedtags%5B0%5D=Scene\
             &excludedtags%5B1%5D=Web&excludedtags%5B2%5D=Application&excludedtags%5B3%5D=Questionable\
             &excludedtags%5B4%5D=Mature&return_tags=true&search_text=&days=7"
        );
        assert!(!url.contains('[') && !url.contains(']') && !url.contains(' '));
    }

    #[test]
    fn sorts_pick_the_query_type() {
        let s = search(r#"{"cmd":"workshopSearch","q":"rain &key=x","sort":"popular","page":3}"#).unwrap();
        let url = s.url("http", "K");
        assert!(url.starts_with("http://api.steampowered.com/"));
        assert!(url.contains("query_type=9&page=3&") && !url.contains("days"));
        assert!(url.ends_with("search_text=rain%20%26key%3Dx"));
        let s = search(r#"{"cmd":"workshopSearch","sort":"recent"}"#).unwrap();
        assert!(s.url("https", "K").contains("query_type=1&"));
    }

    #[test]
    fn refuses_bad_arguments() {
        for bad in
            [r#""sort":"best""#, r#""page":0"#, r#""page":401"#, r#""page":"2""#, r#""q":5"#, r#""sort":1"#]
        {
            assert!(search(&format!(r#"{{"cmd":"workshopSearch",{bad}}}"#)).is_err(), "{bad}");
        }
        let long = "a".repeat(201);
        assert!(search(&format!(r#"{{"cmd":"workshopSearch","q":"{long}"}}"#)).is_err());
        assert!(search(&format!(r#"{{"cmd":"workshopSearch","q":"{}"}}"#, "a".repeat(200))).is_ok());
    }
}
