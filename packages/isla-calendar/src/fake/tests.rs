//! Tests of the fake helper's data logic over the packaged fixture.

use chrono::NaiveDate;
use serde_json::{Value, json};

use super::fixture::{at_minute, load};
use super::state::State;
use super::{edit, reads, series, writes};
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

#[test]
fn fixture_today_has_ten_events_with_the_daily_at_ten() {
    let s = world();
    let day = (
        at_minute(NaiveDate::from_ymd_opt(2026, 10, 6).unwrap(), 0),
        at_minute(NaiveDate::from_ymd_opt(2026, 10, 7).unwrap(), 0),
    );
    let today: Vec<_> =
        [WORK, PERSONAL].iter().flat_map(|a| s.shown(a, day.0, day.1)).filter(|e| e.start >= day.0).collect();
    assert_eq!(today.len(), 10);
    let daily = today.iter().find(|e| e.title == "Daily · Reservations").unwrap();
    assert_eq!(daily.start, day.0 + 10 * 3_600_000);
}

#[test]
fn rsvp_sets_my_response_and_the_self_attendee() {
    let mut s = world();
    let args = json!({"id": 1, "cmd": "rsvp", "account": WORK, "calendar": "team.work@group.calendar.google.com",
        "event": "ev102", "response": "accepted", "comment": "Chego 5 min atrasado"});
    let (result, emits) = writes::rsvp(&mut s, &req(args)).unwrap();
    assert_eq!(result["event"]["myResponse"], "accepted");
    let me = find(&s, "ev102").attendees.iter().find(|a| a.is_self).unwrap();
    assert_eq!((me.response_status.as_str(), me.comment.as_str()), ("accepted", "Chego 5 min atrasado"));
    assert_eq!(emits[0].0, "snapshot");
}

#[test]
fn writes_to_a_reader_calendar_are_read_only() {
    let mut s = world();
    let args = json!({"id": 1, "cmd": "rsvp", "account": PERSONAL, "calendar": "bday.personal@group.calendar.google.com",
        "event": "ev98", "response": "declined"});
    let error = writes::rsvp(&mut s, &req(args)).unwrap_err();
    assert_eq!(error.downcast_ref::<crate::proto::Failure>().unwrap().code, "readOnly");
}

#[test]
fn following_split_moves_later_instances_to_a_new_series() {
    let mut s = world();
    let target = find(&s, "daily_20261008").clone();
    let draft = crate::model::Draft { title: Some("Daily new".into()), ..Default::default() };
    let names = s.names();
    let change =
        series::Change { draft: &draft, scope: "following", meet: None, names: &names, limit: s.window.1 };
    let saved = series::update(&mut s.events, &target.id, &change).unwrap();
    let new_series = saved.recurring_event_id.clone().unwrap();
    assert_ne!(new_series, "daily");
    assert!(new_series.starts_with("daily_R"));
    for e in s.events.iter().filter(|e| e.title.starts_with("Daily")) {
        let later = e.start >= target.start;
        assert_eq!(e.recurring_event_id.as_deref() == Some(new_series.as_str()), later, "{}", e.id);
        assert_eq!(e.title == "Daily new", later);
        if !later {
            assert!(e.recurrence[0].contains(";UNTIL="), "{:?}", e.recurrence);
        }
    }
}

#[test]
fn remove_and_restore_round_trip() {
    let mut s = world();
    let args = json!({"id": 1, "cmd": "create", "account": WORK, "calendar": "voce@trabalho.example", "meet": true,
        "draft": {"title": "Review", "start": at_minute(s_base(), 900), "end": at_minute(s_base(), 930)}});
    let (created, _) = writes::create(&mut s, &req(args)).unwrap();
    let id = created["event"]["id"].as_str().unwrap().to_owned();
    let code = created["event"]["meet"]["code"].as_str().unwrap().to_owned();
    assert_eq!(code.len(), 12);
    assert_eq!(edit::meet_code(&id), code);
    let before = find(&s, &id).clone();
    let remove = json!({"id": 2, "cmd": "remove", "account": WORK, "calendar": "voce@trabalho.example", "event": id, "scope": "instance"});
    let (undo, _) = writes::remove(&mut s, &req(remove)).unwrap();
    assert!(!s.events.iter().any(|e| e.id == id));
    let (restored, _) =
        writes::restore(&mut s, &req(json!({"id": 3, "cmd": "restore", "undo": undo["undo"]}))).unwrap();
    assert_eq!(restored["event"]["id"], json!(id));
    assert_eq!(find(&s, &id), &before);
}

#[test]
fn removing_an_invite_declines_it_and_undo_answers_back() {
    let mut s = world();
    let target = find(&s, "ev101").clone();
    let undo = series::remove(&mut s.events, &target, "instance", "voce@trabalho.example");
    assert_eq!(find(&s, "ev101").my_response, "declined");
    edit::restore(&mut s.events, &undo).unwrap();
    assert_eq!(find(&s, "ev101"), &target);
}

#[test]
fn removing_a_whole_series_of_mine_removes_every_instance() {
    let mut s = world();
    let rules = vec!["RRULE:FREQ=WEEKLY;BYDAY=MO,WE".to_owned()];
    let first = crate::model::Event {
        id: "mine".into(),
        account: WORK.into(),
        start: at_minute(s_base(), 1440 + 480),
        end: at_minute(s_base(), 1440 + 510),
        organizer: crate::model::Organizer { is_self: true, ..Default::default() },
        ..Default::default()
    };
    let head = edit::insert_series(&mut s.events, first, &rules, s.window.1);
    assert_eq!(head.recurrence_text, "Monday and Wednesday");
    assert!(s.events.iter().filter(|e| e.recurring_event_id.as_deref() == Some("mine")).count() > 10);
    let undo = series::remove(&mut s.events, &head, "all", "");
    assert!(!s.events.iter().any(|e| e.recurring_event_id.as_deref() == Some("mine")));
    edit::restore(&mut s.events, &undo);
    assert!(s.events.iter().any(|e| e.id == head.id));
}

#[test]
fn search_folds_case_and_accents() {
    let mut s = world();
    let (result, _) = reads::search(&mut s, &req(json!({"id": 1, "cmd": "search", "q": "KATIA"}))).unwrap();
    assert_eq!(result["events"][0]["title"], "Dentist, Dr. Kátia");
    let (result, _) =
        reads::search(&mut s, &req(json!({"id": 1, "cmd": "search", "q": "fernanda"}))).unwrap();
    assert_eq!(result["events"][0]["id"], "ev102");
}

fn s_base() -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 10, 6).unwrap()
}
