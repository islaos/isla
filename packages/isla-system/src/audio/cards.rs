//! PipeWire's sound cards and the running rate from pw-dump's JSON, parsed once, with the island's old JavaScript semantics (`||`, `??`, `===`).

use serde_json::{Map, Value, json};

const DEVICE: &str = "PipeWire:Interface:Device";
const NODE: &str = "PipeWire:Interface:Node";

/// `{"cards": [...], "rate": n}` from pw-dump's output: anything but a
/// JSON array is no cards and rate 0. Invalid UTF-8 (a name a client
/// chose) becomes U+FFFD, as the island's old decoding did, instead of
/// losing the whole dump; valid UTF-8 is not copied.
pub fn summary(text: &[u8]) -> Value {
    let all = match serde_json::from_str(&String::from_utf8_lossy(text)) {
        Ok(Value::Array(all)) => all,
        _ => Vec::new(),
    };
    json!({ "cards": cards(&all), "rate": running_rate(&all) })
}

/// Each audio device with its profiles (those not unavailable, plus the
/// one in use) and the profile in use; a device left with no profile is
/// dropped. `[{ id, description, profiles: [{ index, description }],
/// current }]`.
fn cards(all: &[Value]) -> Vec<Value> {
    all.iter().filter(|o| is(o, DEVICE) && class(o) == Some("Audio/Device")).filter_map(card).collect()
}

fn card(o: &Value) -> Option<Value> {
    let info = &o["info"];
    let params = info.get("params");
    let current = params
        .and_then(|p| first(p.get("Profile")?))
        .and_then(|p| p.get("index"))
        .filter(|index| !index.is_null())
        .cloned()
        .unwrap_or(json!(-1));
    let enumerated = params.and_then(|p| p.get("EnumProfile")).and_then(Value::as_array);
    let profiles: Vec<Value> = enumerated
        .into_iter()
        .flatten()
        .filter(|p| {
            p.get("available").and_then(Value::as_str) != Some("no") || same(p.get("index"), &current)
        })
        .map(profile)
        .collect();
    if profiles.is_empty() {
        return None;
    }
    let props = &info["props"];
    let description = truthy_of(props, &["device.description", "device.nick", "device.name"])
        .unwrap_or_else(|| json!("Sound card"));
    let mut card = Map::new();
    if let Some(id) = o.get("id") {
        card.insert("id".into(), id.clone());
    }
    card.insert("description".into(), description);
    card.insert("profiles".into(), Value::Array(profiles));
    card.insert("current".into(), current);
    Some(Value::Object(card))
}

fn profile(p: &Value) -> Value {
    let index = p.get("index");
    let description = truthy_of(p, &["description", "name"])
        .unwrap_or_else(|| Value::String(format!("Profile {}", js_string(index))));
    let mut out = Map::new();
    if let Some(index) = index {
        out.insert("index".into(), index.clone());
    }
    out.insert("description".into(), description);
    Value::Object(out)
}

/// The rate the graph runs at: the negotiated format of the first running
/// output (an Audio/Sink node in state "running"), 0 while nothing plays.
fn running_rate(all: &[Value]) -> Value {
    all.iter()
        .filter(|o| is(o, NODE) && o["info"].get("state").and_then(Value::as_str) == Some("running"))
        .filter(|o| class(o) == Some("Audio/Sink"))
        .filter_map(|o| first(o["info"].get("params")?.get("Format")?)?.get("rate"))
        .find(|rate| rate.as_f64().is_some_and(|r| r > 0.0))
        .cloned()
        .unwrap_or(json!(0))
}

fn is(o: &Value, kind: &str) -> bool {
    o.get("type").and_then(Value::as_str) == Some(kind)
}

fn class(o: &Value) -> Option<&str> {
    o.get("info")?.get("props")?.get("media.class")?.as_str()
}

/// `list[0]` of an array, else nothing.
fn first(list: &Value) -> Option<&Value> {
    list.as_array()?.first()
}

/// `a || b || ...`: the first of `keys` whose value is truthy.
fn truthy_of(object: &Value, keys: &[&str]) -> Option<Value> {
    keys.iter().filter_map(|key| object.get(key)).find(|v| truthy(v)).cloned()
}

fn truthy(value: &Value) -> bool {
    match value {
        Value::Null => false,
        Value::Bool(b) => *b,
        Value::Number(n) => n.as_f64().is_some_and(|n| n != 0.0),
        Value::String(s) => !s.is_empty(),
        Value::Array(_) | Value::Object(_) => true,
    }
}

/// `a === b`, with a missing `a` (undefined) equal to nothing here.
fn same(a: Option<&Value>, b: &Value) -> bool {
    match (a, b) {
        (Some(Value::Number(a)), Value::Number(b)) => a.as_f64() == b.as_f64(),
        (Some(a @ (Value::Null | Value::Bool(_) | Value::String(_))), b) => a == b,
        _ => false,
    }
}

/// `"" + value` for the profile's fallback name.
fn js_string(value: Option<&Value>) -> String {
    match value {
        None => "undefined".into(),
        Some(Value::Null) => "null".into(),
        Some(Value::String(s)) => s.clone(),
        Some(Value::Number(n)) => match (n.as_i64(), n.as_f64()) {
            (Some(i), _) => i.to_string(),
            (None, Some(f)) if f.fract() == 0.0 && f.abs() < 1e21 => format!("{f:.0}"),
            _ => n.to_string(),
        },
        Some(Value::Bool(b)) => b.to_string(),
        Some(Value::Array(items)) => items
            .iter()
            .map(|item| if item.is_null() { String::new() } else { js_string(Some(item)) })
            .collect::<Vec<_>>()
            .join(","),
        Some(Value::Object(_)) => "[object Object]".into(),
    }
}
