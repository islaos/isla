//! One `wallhavenSearch` on its own thread: the key lookup, the API call,
//! the reply's items, and the id map the thumbs and downloads read.

use std::sync::atomic::Ordering;

use serde_json::{Value, json};

use super::fetch::{self, Fail, Kind, fail};
use super::params::Search;
use super::{Shared, Urls, key, reject, thumbs, url};
use crate::proto::Req;
use crate::web::ids;

pub fn run(shared: &Shared, search: &Search, req: Req) {
    match fetch_page(shared, search) {
        Ok(reply) => req.ok(reply),
        Err(error) => reject(req, "search", &error),
    }
}

fn fetch_page(shared: &Shared, search: &Search) -> Result<Value, Fail> {
    let key = key::KEYRING.lookup(&shared.tool);
    let dir = shared.cache_dir()?;
    if search.page == 1 {
        thumbs::evict(dir);
    }
    let scheme = fetch::scheme(&shared.net);
    let url = format!("{scheme}://wallhaven.cc/api/v1/search?{}", search.query(key.is_some()));
    // A file, not curl's stdout: curl truncates a file before a retry,
    // while a pipe would get every attempt's body one after the other.
    let n = shared.searches.fetch_add(1, Ordering::Relaxed);
    let part = dir.join(format!("search-{n}.part"));
    let fetched = fetch::run(&shared.net, Kind::Search, &url, &part, key.as_deref());
    let body = std::fs::read(&part);
    let _ = std::fs::remove_file(&part);
    let reply = fetched?;
    fetch::status(&reply)?;
    if reply.content_type != "application/json" {
        return Err(fail("failed", format!("content type {}", reply.content_type)));
    }
    let body = body.map_err(|error| fail("failed", error.to_string()))?;
    let value: Value = serde_json::from_slice(&body).map_err(|_| fail("failed", "the reply is not JSON"))?;
    let (mut result, urls) = page(&value, scheme);
    shared.ids.lock().unwrap_or_else(|e| e.into_inner()).remember(urls, ids::MAX_IDS);
    result["keyed"] = json!(key.is_some());
    Ok(result)
}

/// The reply (without `keyed`) and the URLs of its items.
fn page(value: &Value, scheme: &str) -> (Value, Vec<(String, Urls)>) {
    let mut items = Vec::new();
    let mut urls = Vec::new();
    for entry in value["data"].as_array().into_iter().flatten() {
        let (Some(id), Some(full), Some(thumb)) =
            (entry["id"].as_str(), entry["path"].as_str(), entry["thumbs"]["large"].as_str())
        else {
            continue;
        };
        if !url::valid_id(id) || !url::allowed(full, scheme) || !url::allowed(thumb, scheme) {
            continue;
        }
        items.push(json!({
            "id": id,
            "width": entry["dimension_x"].as_u64().unwrap_or(0),
            "height": entry["dimension_y"].as_u64().unwrap_or(0),
            "purity": entry["purity"].as_str().unwrap_or(""),
            "category": entry["category"].as_str().unwrap_or(""),
            "size": entry["file_size"].as_u64().unwrap_or(0),
            "type": entry["file_type"].as_str().unwrap_or(""),
        }));
        urls.push((id.to_string(), Urls { thumb: thumb.to_string(), full: full.to_string() }));
    }
    let meta = &value["meta"];
    let reply = json!({
        "items": items,
        "page": meta["current_page"].as_u64().unwrap_or(1),
        "lastPage": meta["last_page"].as_u64().unwrap_or(1),
        "total": meta["total"].as_u64().unwrap_or(0),
        "seed": meta["seed"].as_str().unwrap_or(""),
    });
    (reply, urls)
}
