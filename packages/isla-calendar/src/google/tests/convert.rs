//! API JSON to model: Meet link sources, the room, all-day times, my
//! response, read only, cancelled events.

use chrono::{Local, NaiveDate, TimeZone};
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
fn times_are_unix_ms() {
    let e = event(&timed(json!({})), &OWNER).unwrap();
    assert_eq!(e.start, 1_791_289_800_000);
    assert_eq!(e.end - e.start, 15 * 60 * 1000);
    assert!(!e.all_day);
}

#[test]
fn all_day_is_local_midnight_end_exclusive() {
    let item = timed(json!({ "start": { "date": "2026-10-06" }, "end": { "date": "2026-10-07" } }));
    let e = event(&item, &OWNER).unwrap();
    let midnight = |d: u32| {
        let naive = NaiveDate::from_ymd_opt(2026, 10, d).unwrap().and_hms_opt(0, 0, 0).unwrap();
        Local.from_local_datetime(&naive).earliest().unwrap().timestamp_millis()
    };
    assert!(e.all_day);
    assert_eq!((e.start, e.end), (midnight(6), midnight(7)));
}

#[test]
fn meet_from_conference_data() {
    let item = timed(json!({ "conferenceData": {
        "conferenceId": "xkp-qwrt-tyu",
        "entryPoints": [
            { "entryPointType": "phone", "uri": "tel:+55-11-5555" },
            { "entryPointType": "video", "uri": "https://meet.google.com/xkp-qwrt-tyu" },
        ],
    }, "hangoutLink": "https://meet.google.com/other-link-aaa" }));
    let meet = event(&item, &OWNER).unwrap().meet.unwrap();
    assert_eq!(meet.uri, "https://meet.google.com/xkp-qwrt-tyu");
    assert_eq!(meet.code, "xkp-qwrt-tyu");
    assert_eq!(meet.source, "conferenceData");
}

#[test]
fn meet_from_hangout_link() {
    let item = timed(json!({ "hangoutLink": "https://meet.google.com/abc-defg-hij" }));
    let meet = event(&item, &OWNER).unwrap().meet.unwrap();
    assert_eq!((meet.code.as_str(), meet.source.as_str()), ("abc-defg-hij", "conferenceData"));
}

#[test]
fn meet_from_description_link() {
    let item = timed(
        json!({ "location": "Sala 4", "description": "Entrar: https://meet.google.com/qwe-rtyu-iop ok" }),
    );
    let meet = event(&item, &OWNER).unwrap().meet.unwrap();
    assert_eq!(meet.uri, "https://meet.google.com/qwe-rtyu-iop");
    assert_eq!(meet.source, "description");
    let item = timed(json!({ "location": "meet.google.com/qwe-rtyu-iop" }));
    assert_eq!(event(&item, &OWNER).unwrap().meet.unwrap().source, "location");
    assert!(event(&timed(json!({})), &OWNER).unwrap().meet.is_none());
}

#[test]
fn resource_attendee_is_the_room() {
    let item = timed(json!({ "attendees": [
        { "email": "me@work.example", "self": true, "organizer": true, "responseStatus": "accepted" },
        { "email": "c_123@resource.calendar.google.com", "displayName": "Sala Ipanema, 4º andar",
          "resource": true, "responseStatus": "accepted" },
        { "email": "ana@work.example", "displayName": "Ana", "responseStatus": "tentative", "optional": true },
    ] }));
    let e = event(&item, &OWNER).unwrap();
    assert_eq!(e.room, "Sala Ipanema, 4º andar");
    let emails: Vec<&str> = e.attendees.iter().map(|a| a.email.as_str()).collect();
    assert_eq!(emails, ["me@work.example", "ana@work.example"]);
    assert!(e.attendees[1].optional);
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
