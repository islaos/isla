//! Write bodies: RSVP patch, insert body and query, series split rules.

use serde_json::json;

use crate::google::body::{draft_body, meet_request, rsvp_body, write_query};
use crate::google::rrule::{continue_after, end_before, has_count};
use crate::model::Draft;

#[test]
fn rsvp_patches_the_self_attendee() {
    let event = json!({ "attendees": [
        { "email": "camila@work.example", "organizer": true, "responseStatus": "accepted" },
        { "email": "me@work.example", "self": true, "responseStatus": "needsAction" },
    ] });
    let body = rsvp_body(&event, "me@work.example", "declined", Some("Conflito com outra reunião"));
    assert_eq!(
        body,
        json!({ "attendees": [
            { "email": "camila@work.example", "organizer": true, "responseStatus": "accepted" },
            { "email": "me@work.example", "self": true, "responseStatus": "declined",
              "comment": "Conflito com outra reunião" },
        ] })
    );
    // Not listed (invited through a group): added by address.
    let body = rsvp_body(&json!({ "attendees": [] }), "me@work.example", "accepted", None);
    assert_eq!(body, json!({ "attendees": [{ "email": "me@work.example", "responseStatus": "accepted" }] }));
}

#[test]
fn insert_body_and_query() {
    let draft = Draft {
        title: Some("Revisão".into()),
        start: Some(1_791_289_800_000),
        end: Some(1_791_291_600_000),
        attendees: Some(vec!["ana@work.example".into()]),
        reminders: Some(Some(vec![10])),
        recurrence: Some(vec!["RRULE:FREQ=WEEKLY;BYDAY=TU".into()]),
        ..Draft::default()
    };
    let mut body = draft_body(&draft, None, "America/Sao_Paulo").unwrap();
    body["conferenceData"] = meet_request();
    assert_eq!(body["summary"], "Revisão");
    assert_eq!(body["start"]["timeZone"], "America/Sao_Paulo");
    let start = chrono::DateTime::parse_from_rfc3339(body["start"]["dateTime"].as_str().unwrap()).unwrap();
    assert_eq!(start.timestamp_millis(), 1_791_289_800_000);
    assert_eq!(body["attendees"], json!([{ "email": "ana@work.example" }]));
    assert_eq!(
        body["reminders"],
        json!({ "useDefault": false, "overrides": [{ "method": "popup", "minutes": 10 }] })
    );
    assert_eq!(body["recurrence"], json!(["RRULE:FREQ=WEEKLY;BYDAY=TU"]));
    let request = &body["conferenceData"]["createRequest"];
    assert_eq!(request["conferenceSolutionKey"]["type"], "hangoutsMeet");
    assert!(request["requestId"].as_str().is_some_and(|id| !id.is_empty()));
    assert_ne!(meet_request()["createRequest"]["requestId"], request["requestId"], "request ids are unique");
    let query = write_query(true);
    assert!(query.contains(&("conferenceDataVersion", "1".into())));
    assert!(query.contains(&("sendUpdates", "all".into())));
    assert!(write_query(false).contains(&("sendUpdates", "none".into())));
}

#[test]
fn update_body_keeps_only_given_fields() {
    let base = json!({ "start": { "dateTime": "2026-10-06T09:30:00-03:00" }, "end": { "dateTime": "2026-10-06T09:45:00-03:00" },
        "attendees": [{ "email": "ana@work.example", "responseStatus": "accepted" }] });
    let draft = Draft {
        end: Some(1_791_291_600_000),
        attendees: Some(vec!["ana@work.example".into(), "bia@work.example".into()]),
        reminders: Some(None),
        ..Draft::default()
    };
    let body = draft_body(&draft, Some(&base), "UTC").unwrap();
    assert!(body.get("summary").is_none());
    assert!(body["start"]["dateTime"].is_string(), "start completed from the event");
    assert_eq!(body["attendees"][0]["responseStatus"], "accepted", "known answers kept");
    assert_eq!(body["attendees"][1], json!({ "email": "bia@work.example" }));
    assert_eq!(body["reminders"], json!({ "useDefault": true }));
}

#[test]
fn all_day_dates_end_exclusive() {
    let midnight = |d: u32| {
        let naive = chrono::NaiveDate::from_ymd_opt(2026, 10, d).unwrap().and_hms_opt(0, 0, 0).unwrap();
        chrono::TimeZone::from_local_datetime(&chrono::Local, &naive).earliest().unwrap().timestamp_millis()
    };
    let draft =
        Draft { start: Some(midnight(6)), end: Some(midnight(8)), all_day: Some(true), ..Draft::default() };
    let body = draft_body(&draft, None, "UTC").unwrap();
    assert_eq!(body["start"], json!({ "date": "2026-10-06" }));
    assert_eq!(body["end"], json!({ "date": "2026-10-08" }));
}

#[test]
fn following_split_sets_until_before_the_instance() {
    // 2026-10-13 12:30 UTC.
    let at = 1_791_894_600_000;
    let counted =
        vec!["RRULE:FREQ=WEEKLY;BYDAY=TU;COUNT=10".to_owned(), "EXDATE:20261020T123000Z".to_owned()];
    assert_eq!(
        end_before(&counted, at, false),
        ["RRULE:FREQ=WEEKLY;BYDAY=TU;UNTIL=20261013T122959Z", "EXDATE:20261020T123000Z"]
    );
    let until = vec!["RRULE:FREQ=DAILY;UNTIL=20261231T000000Z;INTERVAL=2".to_owned()];
    assert_eq!(end_before(&until, at, false), ["RRULE:FREQ=DAILY;INTERVAL=2;UNTIL=20261013T122959Z"]);
    let plain = vec!["RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR".to_owned()];
    assert_eq!(
        end_before(&plain, at, false),
        ["RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR;UNTIL=20261013T122959Z"]
    );
    assert!(has_count(&counted) && !has_count(&plain));
    assert_eq!(continue_after(&counted, 3)[0], "RRULE:FREQ=WEEKLY;BYDAY=TU;COUNT=7");
    assert_eq!(continue_after(&counted, 12)[0], "RRULE:FREQ=WEEKLY;BYDAY=TU;COUNT=1");
}

#[test]
fn all_day_split_ends_the_day_before() {
    let naive = chrono::NaiveDate::from_ymd_opt(2026, 10, 13).unwrap().and_hms_opt(0, 0, 0).unwrap();
    let at =
        chrono::TimeZone::from_local_datetime(&chrono::Local, &naive).earliest().unwrap().timestamp_millis();
    let rules = vec!["RRULE:FREQ=WEEKLY;COUNT=4".to_owned()];
    assert_eq!(end_before(&rules, at, true), ["RRULE:FREQ=WEEKLY;UNTIL=20261012"]);
}
