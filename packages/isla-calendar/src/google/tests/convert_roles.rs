//! API JSON to model: my response, read only calendars, cancelled
//! events, calendar entries and recurrence text.

use serde_json::{Value, json};

use crate::google::convert::{Source, calendar, describe, event};

const OWNER: Source = Source { account: "acc", calendar: "me@work.example", access_role: "owner" };

fn timed(extra: Value) -> Value {
    let mut item = json!({
        "id": "e1", "status": "confirmed", "summary": "Daily",
        "start": { "dateTime": "2026-10-06T09:30:00-03:00" },
        "end": { "dateTime": "2026-10-06T09:45:00-03:00" },
        "organizer": { "email": "me@work.example", "self": true },
    });
    item.as_object_mut().unwrap().extend(extra.as_object().unwrap().clone());
    item
}

#[test]
fn my_response() {
    let invite = timed(json!({
        "organizer": { "email": "camila@work.example" },
        "attendees": [
            { "email": "camila@work.example", "organizer": true, "responseStatus": "accepted" },
            { "email": "me@work.example", "self": true, "responseStatus": "needsAction" },
        ],
    }));
    let e = event(&invite, &OWNER).unwrap();
    assert_eq!(e.my_response, "needsAction");
    assert!(e.read_only, "a guest cannot edit without guestsCanModify");
    // I organize, or nobody is invited: accepted.
    assert_eq!(event(&timed(json!({})), &OWNER).unwrap().my_response, "accepted");
    let organized =
        timed(json!({ "attendees": [{ "email": "ana@work.example", "responseStatus": "needsAction" }] }));
    let e = event(&organized, &OWNER).unwrap();
    assert_eq!(e.my_response, "accepted");
    assert!(!e.read_only);
}

#[test]
fn reader_calendars_are_read_only() {
    let reader = Source { access_role: "reader", ..OWNER };
    assert!(event(&timed(json!({})), &reader).unwrap().read_only);
    let can_modify = timed(json!({ "organizer": { "email": "x@y.example" }, "guestsCanModify": true }));
    assert!(!event(&can_modify, &OWNER).unwrap().read_only);
}

#[test]
fn cancelled_is_skipped() {
    assert!(event(&timed(json!({ "status": "cancelled" })), &OWNER).is_none());
}

#[test]
fn calendar_entry() {
    let item = json!({ "id": "me@work.example", "summary": "me@work.example", "summaryOverride": "Trabalho",
        "backgroundColor": "#4986e7", "accessRole": "owner", "primary": true, "selected": true,
        "defaultReminders": [{ "method": "popup", "minutes": 10 }] });
    let c = calendar(&item, "acc");
    assert_eq!((c.name.as_str(), c.color.as_str(), c.primary), ("Trabalho", "#4986e7", true));
    assert_eq!(c.default_reminders[0].minutes, 10);
}

#[test]
fn recurrence_text_only_for_series() {
    let mut single = event(&timed(json!({})), &OWNER).unwrap();
    describe(&mut single);
    assert_eq!(single.recurrence_text, "");
    // A bare weekly rule takes the instance's weekday (2026-10-06 is a Tuesday).
    let mut weekly = event(&timed(json!({ "recurrence": ["RRULE:FREQ=WEEKLY"] })), &OWNER).unwrap();
    describe(&mut weekly);
    let tuesday = crate::ics::describe(&["RRULE:FREQ=WEEKLY;BYDAY=TU".to_owned()], None);
    assert!(!weekly.recurrence_text.is_empty());
    assert_eq!(weekly.recurrence_text, tuesday);
}
