// Kept listings: sorting a list reply and sorting it again.

use super::*;

/// Sorts a `list` reply's `entries` by `spec`. With `keep`, keeps their
/// keys in place of the requester's previous listing `replaces`, and adds
/// `listing`, the id a later `sort` names.
pub fn listing(mut reply: Map<String, Value>, spec: Spec, keep: bool, replaces: Option<&str>) -> Value {
    let entries = match reply.remove("entries") {
        Some(Value::Array(entries)) => entries,
        _ => Vec::new(),
    };
    let (entries, rows) = sorted(entries, spec);
    if keep {
        let id = LISTINGS.lock().unwrap_or_else(|e| e.into_inner()).add(rows, replaces);
        reply.insert("listing".into(), id.into());
    }
    reply.insert("entries".into(), entries.into());
    Value::Object(reply)
}

/// The `sort` reply: the kept listing's entries, as its `list` reply had
/// them, in `spec` order, as indices.
pub fn resort(listing: &str, spec: Spec) -> Result<Value> {
    let rows = LISTINGS
        .lock()
        .unwrap_or_else(|e| e.into_inner())
        .get(listing)
        .ok_or_else(|| anyhow!("listing {listing} is no longer kept"))?;
    Ok(json!({ "order": order(&rows, spec) }))
}
