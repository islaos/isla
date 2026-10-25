//! Parity with the island's old cards.js: its outputs, recorded on a scrubbed real pw-dump and on edge cases, must come out of `summary` unchanged.

use serde_json::Value;

use super::cards::summary;

/// A real host's pw-dump (names, addresses and serials scrubbed), one
/// object per line.
const DUMP: &str = include_str!("fixtures/pw-dump.jsonl");
/// cards.js's `{cards: parse(dump), rate: runningRate(dump)}` on it.
const DUMP_EXPECTED: &str = include_str!("fixtures/pw-dump.expected.json");
/// `[{input, expected}]`: bad input, fallbacks, unavailable profiles,
/// sinks that do not count; expected as cards.js answered.
const EDGES: &str = include_str!("fixtures/edges.json");

/// The real dump as pw-dump prints it: one array.
fn dump() -> String {
    let objects: Vec<&str> = DUMP.lines().filter(|line| !line.is_empty()).collect();
    format!("[{}]", objects.join(","))
}

#[test]
fn matches_cards_js_on_a_real_dump() {
    let expected: Value = serde_json::from_str(DUMP_EXPECTED).unwrap();
    assert_eq!(summary(dump().as_bytes()), expected);
}

#[test]
fn keeps_the_cards_past_invalid_utf8_in_a_client_name() {
    let mut text = dump().into_bytes();
    text.pop();
    text.extend_from_slice(
        br#",{"id":900,"type":"PipeWire:Interface:Client","info":{"props":{"media.name":"bad "#,
    );
    text.extend_from_slice(&[0xff, 0xfe]);
    text.extend_from_slice(br#" name"}}}]"#);
    assert!(std::str::from_utf8(&text).is_err());
    let expected: Value = serde_json::from_str(DUMP_EXPECTED).unwrap();
    assert_eq!(summary(&text), expected);
}

#[test]
fn matches_cards_js_on_edge_cases() {
    let edges: Vec<Value> = serde_json::from_str(EDGES).unwrap();
    for edge in edges {
        let input = edge["input"].as_str().unwrap();
        assert_eq!(summary(input.as_bytes()), edge["expected"], "input {input}");
    }
}
