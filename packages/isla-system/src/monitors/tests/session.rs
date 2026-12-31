//! How much a request reads: only what it asked, unless a write moves others.

use serde_json::{Value, json};

use super::super::session::{Action, Session};
use super::super::table::find;
use super::{Flaky, flaky};

fn write(session: &mut Session, link: &mut Flaky, id: &str, value: Value) -> Vec<String> {
    let action = Action::Write(find(id).unwrap(), value);
    ids(session.run(link, true, &action).unwrap())
}

fn ids(controls: Vec<Value>) -> Vec<String> {
    controls.iter().map(|control| control["id"].as_str().unwrap().to_string()).collect()
}

#[test]
fn a_plain_write_answers_only_its_control() {
    let (mut session, mut link) = (Session::default(), flaky());
    assert_eq!(write(&mut session, &mut link, "brightness", json!(30)), ["brightness"]);
    // Game mode asked once, the maximum, the write and its read back.
    assert_eq!(link.sent.len(), 4);
    assert_eq!(write(&mut session, &mut link, "brightness", json!(31)), ["brightness"]);
    assert_eq!(link.sent.len(), 7, "game mode is remembered");
}

#[test]
fn a_write_that_moves_others_reads_everything() {
    for (id, value) in [("gameMode", json!("fps")), ("colorPreset", json!("srgb")), ("redGain", json!(10))] {
        let (mut session, mut link) = (Session::default(), flaky());
        assert_eq!(write(&mut session, &mut link, id, value).len(), 14, "{id}");
    }
}

#[test]
fn with_a_game_mode_on_every_write_reads_everything() {
    let (mut session, mut link) = (Session::default(), flaky());
    write(&mut session, &mut link, "gameMode", json!("gamer1"));
    assert_eq!(write(&mut session, &mut link, "brightness", json!(20)).len(), 14);
    assert_eq!(write(&mut session, &mut link, "gameMode", json!("off")).len(), 14);
    assert_eq!(write(&mut session, &mut link, "brightness", json!(21)), ["brightness"]);
}

#[test]
fn a_game_mode_set_before_the_helper_started_is_seen() {
    let (mut session, mut link) = (Session::default(), flaky());
    link.monitor().codes.get_mut(&[0xdc][..]).unwrap().value = 11;
    assert_eq!(write(&mut session, &mut link, "brightness", json!(20)).len(), 14);
}

#[test]
fn a_read_can_name_one_control() {
    let (mut session, mut link) = (Session::default(), flaky());
    let one = Action::Read(find("brightness"));
    assert_eq!(ids(session.run(&mut link, true, &one).unwrap()), ["brightness"]);
    assert_eq!(link.sent.len(), 1);
    link.monitor().basic = true;
    let all = Action::Read(None);
    assert_eq!(ids(session.run(&mut link, true, &all).unwrap()), ["brightness", "contrast"]);
}

#[test]
fn a_refused_write_fails() {
    let (mut session, mut link) = (Session::default(), flaky());
    link.monitor().refused = vec![vec![0x12]];
    let action = Action::Write(find("contrast").unwrap(), json!(10));
    let refused = session.run(&mut link, true, &action).map_err(|fail| fail.code);
    assert_eq!(refused, Err("failed"));
}
