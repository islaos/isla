//! One `workshopSearch` on its own thread: the key lookup, the QueryFiles
//! call, the items that pass the filter, and the preview map the thumbs read.

mod items;

use std::sync::atomic::Ordering;

use serde_json::{Value, json};

use super::params::Search;
use super::{KEYRING, Shared, net, reject};
use crate::proto::Req;
use crate::web::curl::{Fail, fail, read_capped, scheme};
use crate::web::{ids, thumbs};
use items::page;

pub fn run(shared: &Shared, search: &Search, req: Req) {
    match fetch_page(shared, search) {
        Ok(reply) => req.ok(reply),
        Err(error) => reject(req, "search", &error),
    }
}

fn fetch_page(shared: &Shared, search: &Search) -> Result<Value, Fail> {
    let key = KEYRING.lookup(&shared.tool).ok_or_else(|| fail("noKey", "no Steam Web API key stored"))?;
    let dir = shared.cache_dir()?;
    if search.page == 1 {
        thumbs::evict(dir);
    }
    let scheme = scheme(&shared.net);
    let n = shared.searches.fetch_add(1, Ordering::Relaxed);
    let part = dir.join(format!("search-{n}.part"));
    let fetched = net::get(&shared.net, &search.url(scheme, &key), &part);
    let body = read_capped(&part, net::CAP);
    let _ = std::fs::remove_file(&part);
    let reply = fetched?;
    net::status(&reply)?;
    if reply.content_type != "application/json" {
        return Err(fail("failed", format!("content type {}", reply.content_type)));
    }
    let value: Value = serde_json::from_slice(&body?).map_err(|_| fail("failed", "the reply is not JSON"))?;
    let (mut result, previews) = page(&value, scheme, search.page);
    shared.previews.lock().unwrap_or_else(|e| e.into_inner()).remember(previews, ids::MAX_IDS);
    result["keyed"] = json!(true);
    Ok(result)
}
