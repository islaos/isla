//! API JSON to model: Meet link sources, the room, all-day times, my
//! response, read only, cancelled events.

use chrono::{Local, NaiveDate, TimeZone};
use serde_json::{Value, json};

use crate::google::convert::{Source, event};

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
