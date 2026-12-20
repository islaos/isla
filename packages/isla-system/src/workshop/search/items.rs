//! The items of a QueryFiles reply: the filter they pass and the reply
//! and preview map built from them.

use serde_json::{Value, json};

use crate::workshop::params::{APPID, MAX_PAGE, PER_PAGE};
use crate::workshop::{text, url};

const REQUIRED: [&str; 2] = ["Video", "Everyone"];
const EXCLUDED: [&str; 5] = ["Scene", "Web", "Application", "Questionable", "Mature"];

/// A number Steam sends as a number or as a string of digits.
fn number(value: &Value) -> Option<u64> {
    value.as_u64().or_else(|| value.as_str().and_then(|text| text.parse().ok()))
}

/// The item's tags, when it passes the filter (even if the API ignored it).
fn passes(entry: &Value) -> Option<Vec<&str>> {
    let ok = number(&entry["result"]) == Some(1)
        && entry["banned"].as_bool() != Some(true)
        && number(&entry["consumer_appid"]).is_some_and(|appid| appid.to_string() == APPID);
    let tags: Vec<&str> = entry["tags"].as_array()?.iter().filter_map(|tag| tag["tag"].as_str()).collect();
    let rated =
        REQUIRED.iter().all(|tag| tags.contains(tag)) && !EXCLUDED.iter().any(|tag| tags.contains(tag));
    (ok && rated).then_some(tags)
}

/// The reply (without `keyed`) and the preview URL of each item that has
/// a valid one.
pub(super) fn page(value: &Value, scheme: &str, page: u64) -> (Value, Vec<(String, String)>) {
    let mut items = Vec::new();
    let mut previews = Vec::new();
    let response = &value["response"];
    for entry in response["publishedfiledetails"].as_array().into_iter().flatten() {
        let Some(id) = entry["publishedfileid"].as_str().filter(|id| text::valid_id(id)) else { continue };
        let Some(tags) = passes(entry) else { continue };
        let preview = entry["preview_url"].as_str().filter(|preview| url::cdn(preview, scheme));
        let title = text::clean(entry["title"].as_str().unwrap_or(""), 120);
        items.push(json!({
            "id": id,
            "title": if title.is_empty() { id.to_string() } else { title },
            "tags": text::tags(tags.into_iter()),
            "subscriptions": number(&entry["subscriptions"]).unwrap_or(0),
            "size": number(&entry["file_size"]).unwrap_or(0),
            "preview": preview.is_some(),
        }));
        if let Some(preview) = preview {
            previews.push((id.to_string(), preview.to_string()));
        }
    }
    let total = number(&response["total"]).unwrap_or(0);
    let last = total.div_ceil(PER_PAGE).clamp(1, MAX_PAGE);
    (json!({ "items": items, "page": page, "lastPage": last, "total": total }), previews)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn item(id: &str, tags: &[&str]) -> Value {
        let tags: Vec<Value> = tags.iter().map(|tag| json!({ "tag": tag, "display_name": tag })).collect();
        json!({
            "result": 1, "publishedfileid": id, "title": "Rain\u{202E}y", "consumer_appid": 431960,
            "creator_appid": 431960, "banned": false, "file_size": "48211223", "subscriptions": 182334,
            "preview_url": format!("https://images.steamusercontent.com/ugc/{id}/AB/"), "tags": tags,
        })
    }

    #[test]
    fn keeps_only_everyone_videos() {
        let ok = ["Video", "Everyone", "Nature"];
        let mut banned = item("5", &ok);
        banned["banned"] = json!(true);
        let mut other_app = item("6", &ok);
        other_app["consumer_appid"] = json!(730);
        let mut failed = item("7", &ok);
        failed["result"] = json!(9);
        let mut bad_preview = item("8", &ok);
        bad_preview["preview_url"] = json!("https://evil.com/x");
        let details = vec![
            item("1", &ok),
            item("2", &["Video", "Everyone", "Mature"]),
            item("3", &["Scene", "Everyone"]),
            item("4x", &ok),
            banned,
            other_app,
            failed,
            bad_preview,
        ];
        let value = json!({ "response": { "total": 49, "publishedfiledetails": details } });
        let (reply, previews) = page(&value, "https", 2);
        let ids: Vec<&str> =
            reply["items"].as_array().unwrap().iter().map(|i| i["id"].as_str().unwrap()).collect();
        assert_eq!(ids, ["1", "8"]);
        assert_eq!(reply["items"][0]["title"], "Rainy");
        assert_eq!(reply["items"][0]["size"], 48211223);
        assert_eq!(reply["items"][0]["preview"], true);
        assert_eq!(reply["items"][1]["preview"], false);
        assert_eq!(reply["items"][0]["tags"], json!(["Video", "Everyone", "Nature"]));
        assert_eq!((reply["page"].as_u64(), reply["lastPage"].as_u64()), (Some(2), Some(3)));
        assert_eq!(previews.len(), 1);
    }

    #[test]
    fn no_results_and_huge_totals() {
        let (reply, _) = page(&json!({ "response": { "total": 0 } }), "https", 1);
        assert_eq!(reply["items"], json!([]));
        assert_eq!(reply["lastPage"], 1);
        let (reply, _) = page(&json!({ "response": { "total": 1_000_000 } }), "https", 1);
        assert_eq!(reply["lastPage"], 400);
        let (reply, _) = page(&json!("nonsense"), "https", 1);
        assert_eq!(reply["total"], 0);
    }
}
