//! The contract's shapes, validation and monitors of other brands.

use serde_json::{Value, json};

use super::super::controls::{read_all, set};
use super::super::ddc::Reading;
use super::super::table::find;
use super::{Flaky, flaky};

fn named(controls: &[Value], id: &str) -> Value {
    controls.iter().find(|control| control["id"] == id).cloned().unwrap_or(Value::Null)
}

fn change(link: &mut Flaky, id: &str, value: Value) -> Result<(), &'static str> {
    set(link, true, find(id).unwrap(), &value).map(|_| ()).map_err(|fail| fail.code)
}

#[test]
fn every_control_has_the_contracts_shape() {
    let all = read_all(&mut flaky(), true);
    assert_eq!(all.len(), 14);
    let brightness = json!({"id":"brightness","kind":"range","value":80,"min":0,"max":100,"step":1});
    assert_eq!(named(&all, "brightness"), brightness);
    assert_eq!(named(&all, "crosshair"), json!({"id":"crosshair","kind":"toggle","value":false}));
    assert_eq!(named(&all, "colorPreset")["value"], "k6500");
    assert_eq!(named(&all, "gameMode")["choices"].as_array().unwrap().len(), 7);
}

#[test]
fn the_maximum_bounds_the_choices() {
    let mut link = flaky();
    link.monitor().codes.insert(vec![0xf8, 0xe1, 0x51], Reading { value: 1, max: 2 });
    let overdrive = named(&read_all(&mut link, true), "overdrive");
    assert_eq!(overdrive["choices"], json!(["off", "weak", "medium"]));
    assert_eq!(change(&mut link, "overdrive", json!("strong")), Err("invalid"));
}

#[test]
fn values_outside_the_control_are_never_written() {
    let mut link = flaky();
    for (id, value) in [
        ("brightness", json!(101)),
        ("brightness", json!(-1)),
        ("brightness", json!("50")),
        ("crosshair", json!(1)),
        ("gameMode", json!("mmo")),
    ] {
        assert_eq!(change(&mut link, id, value), Err("invalid"), "{id}");
    }
    assert_eq!(link.writes(), 0);
    assert!(find("input").is_none() && find("").is_none());
}

#[test]
fn a_write_moves_what_the_monitor_moves() {
    let mut link = flaky();
    assert_eq!(change(&mut link, "redGain", json!(40)), Ok(()));
    let all = read_all(&mut link, true);
    assert_eq!(named(&all, "redGain")["value"], 40);
    assert_eq!(named(&all, "colorPreset")["value"], "user");
    link.deaf = 9;
    assert_eq!(change(&mut link, "brightness", json!(1)), Err("failed"));
}

#[test]
fn another_brand_gets_only_the_standard_codes() {
    let mut link = flaky();
    let all = read_all(&mut link, false);
    let ids: Vec<&str> = all.iter().map(|control| control["id"].as_str().unwrap()).collect();
    assert_eq!(ids, ["brightness", "contrast", "colorPreset", "redGain", "greenGain", "blueGain"]);
    let refused = set(&mut link, false, find("overdrive").unwrap(), &json!("weak"));
    assert_eq!(refused.map(|_| ()).map_err(|fail| fail.code), Err("invalid"));
    assert!(link.sent.iter().all(|frame| frame[3] != 0xf8 && frame[3] != 0xdc), "never even asked");
}
