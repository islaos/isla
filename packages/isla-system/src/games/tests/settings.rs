//! Settings validation: the defaults, a full round trip, and each invalid
//! field rejected with its name in the message.

use serde_json::{Value, json};

use crate::games::settings::Settings;

fn valid() -> Value {
    json!({
        "limit": 60,
        "method": "early",
        "overlay": { "shown": true, "preset": "detailed", "position": "top-left" },
        "exceptions": [
            { "appid": "949230", "name": "Cities: Skylines II", "exe": "Cities2", "wine": true, "limit": 0 },
            { "appid": "", "name": "Native thing", "exe": "game.x86_64", "wine": false, "limit": 144 }
        ]
    })
}

/// The error for `valid()` with `path` set to `value` (null removes it).
fn error(path: &str, value: Value) -> String {
    let mut doc = valid();
    let mut at = &mut doc;
    let parts: Vec<&str> = path.split('.').collect();
    for part in &parts[..parts.len() - 1] {
        at = match part.parse::<usize>() {
            Ok(i) => &mut at[i],
            Err(_) => &mut at[*part],
        };
    }
    let last = parts[parts.len() - 1];
    if value.is_null() {
        at.as_object_mut().unwrap().remove(last);
    } else if let Ok(i) = last.parse::<usize>() {
        at[i] = value;
    } else {
        at[last] = value;
    }
    Settings::parse(&doc).unwrap_err()
}

#[test]
fn defaults_and_round_trip() {
    let defaults = Settings::default().to_json();
    assert_eq!(
        defaults,
        json!({ "limit": 0, "method": "early",
                "overlay": { "shown": true, "preset": "detailed", "position": "top-left" },
                "exceptions": [] })
    );
    let parsed = Settings::parse(&valid()).unwrap();
    assert_eq!(parsed.to_json(), valid());
    assert_eq!(parsed.exceptions[0].file(), "wine-Cities2.conf");
    assert_eq!(parsed.exceptions[1].file(), "game.x86_64.conf");
}

#[test]
fn each_invalid_field_is_named() {
    let cases = [
        ("limit", json!(1001), "limit:"),
        ("limit", json!(-1), "limit:"),
        ("limit", json!(60.5), "limit:"),
        ("limit", Value::Null, "limit:"),
        ("method", json!("fast"), "method:"),
        ("overlay", json!(true), "overlay:"),
        ("overlay.shown", json!("yes"), "overlay.shown:"),
        ("overlay.preset", json!("full"), "overlay.preset:"),
        ("overlay.position", json!("middle"), "overlay.position:"),
        ("exceptions", json!({}), "exceptions:"),
        ("exceptions.0", json!(3), "exceptions[0]:"),
        ("exceptions.0.appid", json!("12a"), "exceptions[0].appid:"),
        ("exceptions.0.appid", json!("1".repeat(21)), "exceptions[0].appid:"),
        ("exceptions.0.appid", json!(949230), "exceptions[0].appid:"),
        ("exceptions.0.name", json!(""), "exceptions[0].name:"),
        ("exceptions.0.name", json!("x".repeat(121)), "exceptions[0].name:"),
        ("exceptions.0.name", json!("a\nb"), "exceptions[0].name:"),
        ("exceptions.0.name", json!("evil\u{202e}gnp"), "exceptions[0].name:"),
        ("exceptions.0.wine", json!(1), "exceptions[0].wine:"),
        ("exceptions.0.exe", json!(""), "exceptions[0].exe:"),
        ("exceptions.0.exe", json!("x".repeat(65)), "exceptions[0].exe:"),
        ("exceptions.0.exe", json!("../x"), "exceptions[0].exe:"),
        ("exceptions.0.exe", json!("a\\b"), "exceptions[0].exe:"),
        ("exceptions.0.exe", json!(".hidden"), "exceptions[0].exe:"),
        ("exceptions.0.exe", json!("a\u{7}"), "exceptions[0].exe:"),
        ("exceptions.0.exe", json!("Cities2.EXE"), "exceptions[0].exe:"),
        ("exceptions.0.limit", json!(5000), "exceptions[0].limit:"),
        ("exceptions.1.exe", json!("MangoHud"), "exceptions[1].exe:"),
    ];
    for (path, value, expected) in cases {
        let message = error(path, value.clone());
        assert!(message.starts_with(expected), "{path} = {value}: {message}");
    }
}

#[test]
fn exceptions_are_unique_and_capped() {
    let mut doc = valid();
    doc["exceptions"][1] =
        json!({ "appid": "1", "name": "Again", "exe": "Cities2", "wine": true, "limit": 30 });
    assert!(Settings::parse(&doc).unwrap_err().starts_with("exceptions[1].exe:"));
    // The same name as a native exe is another file.
    doc["exceptions"][1]["wine"] = json!(false);
    assert!(Settings::parse(&doc).is_ok());
    // A native `wine-X` would be the Wine `X`'s file.
    doc["exceptions"][1]["exe"] = json!("wine-Cities2");
    assert!(Settings::parse(&doc).unwrap_err().starts_with("exceptions[1].exe:"));
    let many: Vec<Value> = (0..65)
        .map(|k| json!({ "appid": "", "name": "G", "exe": format!("g{k}"), "wine": true, "limit": 0 }))
        .collect();
    doc["exceptions"] = Value::Array(many);
    assert!(Settings::parse(&doc).unwrap_err().starts_with("exceptions:"));
    doc["exceptions"].as_array_mut().unwrap().pop();
    assert!(Settings::parse(&doc).is_ok());
}
