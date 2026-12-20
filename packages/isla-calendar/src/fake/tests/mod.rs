//! Tests of the fake helper's data logic over the packaged fixture.

mod data;
mod edits;

use chrono::NaiveDate;
use serde_json::Value;

use super::fixture::load;
use super::state::State;
use crate::proto::Req;

const WORK: &str = "account_1780000000_1";
const PERSONAL: &str = "account_1780000000_0";

fn world() -> State {
    let base = NaiveDate::from_ymd_opt(2026, 10, 6).unwrap();
    let fixture = load(concat!(env!("CARGO_MANIFEST_DIR"), "/fixtures/mock.json"), base).unwrap();
    let mut s = State::new(fixture);
    s.on = vec![WORK.into(), PERSONAL.into()];
    s
}

fn req(value: Value) -> Req {
    Req::parse(&value.to_string()).unwrap()
}

fn find<'a>(s: &'a State, id: &str) -> &'a crate::model::Event {
    s.events.iter().find(|e| e.id == id).unwrap()
}

fn s_base() -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 10, 6).unwrap()
}
