//! Tests of the `tailscale` event against a Status shaped like tailscaled's.

use serde_json::{Value, json};

use super::{build, is_operator};

/// Trimmed from a real `GET /localapi/v0/status`, names changed.
fn status() -> Value {
    json!({
        "Version": "1.102.5-t0123456789",
        "BackendState": "Running",
        "TailscaleIPs": ["100.101.102.103", "fd7a:115c:a1e0::1"],
        "Self": {
            "ID": "nSELF1CNTRL", "HostName": "desktop", "DNSName": "desktop.example.ts.net.",
            "OS": "linux", "TailscaleIPs": ["100.101.102.103", "fd7a:115c:a1e0::1"], "Online": true
        },
        "CurrentTailnet": { "Name": "example.ts.net", "MagicDNSSuffix": "example.ts.net", "MagicDNSEnabled": true },
        "Peer": {
            "nodekey:aaa": {
                "ID": "nABC123CNTRL", "HostName": "homelab", "DNSName": "homelab.example.ts.net.",
                "OS": "linux", "TailscaleIPs": ["100.64.0.9"], "Online": true,
                "ExitNode": true, "ExitNodeOption": true
            },
            "nodekey:bbb": {
                "ID": "n123", "HostName": "atlas", "DNSName": "atlas.example.ts.net.",
                "OS": "linux", "TailscaleIPs": ["100.64.0.2"], "Online": true,
                "ExitNode": false, "ExitNodeOption": false
            },
            "nodekey:ccc": {
                "ID": "n456", "HostName": "Pixel\u{7}9", "DNSName": "",
                "OS": "android", "TailscaleIPs": [], "Online": false
            },
            "nodekey:ddd": {
                "ID": "n789", "HostName": "ignored", "DNSName": "Bravo.example.ts.net.",
                "OS": "macOS", "TailscaleIPs": ["100.64.0.4"], "Online": false
            }
        }
    })
}

#[test]
fn builds_the_compact_event() {
    let event = build(&status(), false);
    assert_eq!(event["state"], "running");
    assert_eq!(event["tailnet"], "example.ts.net");
    assert_eq!(event["self"], json!({ "name": "desktop", "ip": "100.101.102.103" }));
    assert_eq!(event["operator"], false);
    assert_eq!(event["exitNode"], json!({ "id": "nABC123CNTRL", "name": "homelab" }));
    assert_eq!(
        event["peers"][0],
        json!({ "id": "n123", "name": "atlas", "os": "linux", "ip": "100.64.0.2",
                "online": true, "exitNode": false, "exitNodeOption": false })
    );
}

#[test]
fn peers_sort_online_first_then_by_name() {
    let event = build(&status(), true);
    let names: Vec<&str> =
        event["peers"].as_array().unwrap().iter().map(|p| p["name"].as_str().unwrap()).collect();
    assert_eq!(names, ["atlas", "homelab", "Bravo", "Pixel9"]);
    assert_eq!(event["peers"][3]["ip"], "", "no address");
    assert_eq!(event["peers"][3]["exitNodeOption"], false, "missing fields are false");
}

#[test]
fn names_fall_back_and_are_cleaned_and_capped() {
    let mut status = status();
    status["Peer"]["nodekey:bbb"]["DNSName"] = json!("");
    status["Peer"]["nodekey:bbb"]["HostName"] = json!("x".repeat(80));
    status["Peer"]["nodekey:bbb"]["OS"] = json!("o".repeat(40));
    let event = build(&status, false);
    let long = event["peers"].as_array().unwrap().iter().find(|p| p["id"] == "n123").unwrap().clone();
    assert_eq!(long["name"].as_str().unwrap().len(), 64);
    assert_eq!(long["os"].as_str().unwrap().len(), 32);
}

#[test]
fn caps_the_peers_and_maps_the_states() {
    let mut status = status();
    let many: serde_json::Map<String, Value> = (0..150)
        .map(|i| (format!("k{i}"), json!({ "ID": format!("n{i:03}"), "HostName": "same" })))
        .collect();
    status["Peer"] = Value::Object(many);
    status["BackendState"] = json!("NeedsLogin");
    status["CurrentTailnet"] = Value::Null;
    status["Peer"]["k0"]["ExitNode"] = json!(true);
    let event = build(&status, false);
    assert_eq!(event["peers"].as_array().unwrap().len(), 100);
    assert_eq!(event["peers"][0]["id"], "n000", "ties by id");
    assert_eq!(event["state"], "needsLogin");
    assert_eq!(event["tailnet"], "");
    for (backend, state) in [("Stopped", "stopped"), ("NoState", "starting"), ("InUseOtherUser", "otherUser")]
    {
        assert_eq!(build(&json!({ "BackendState": backend }), false)["state"], state);
    }
    assert_eq!(build(&json!({}), false)["exitNode"], Value::Null);
}

#[test]
fn operator_is_root_or_the_prefs_user() {
    let prefs = json!({ "OperatorUser": "aly", "WantRunning": true });
    assert!(is_operator(&prefs, 1000, "aly"));
    assert!(!is_operator(&prefs, 1000, "bob"));
    assert!(is_operator(&json!({ "OperatorUser": "" }), 0, "root"));
    assert!(!is_operator(&json!({ "OperatorUser": "" }), 1000, ""));
}
