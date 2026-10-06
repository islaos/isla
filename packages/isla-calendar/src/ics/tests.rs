//! Tests of the ICS parser, the recurrence texts and the address check.

use chrono::{NaiveDate, TimeZone, Utc};

use super::time::local_ms;
use super::{describe, lines, meet_from_text, parse, valid_url};
use crate::model::Event;

const ME: &str = "voce@trabalho.example";

fn utc(y: i32, m: u32, d: u32, h: u32, min: u32) -> i64 {
    Utc.with_ymd_and_hms(y, m, d, h, min, 0).unwrap().timestamp_millis()
}

fn local(y: i32, m: u32, d: u32) -> i64 {
    local_ms(NaiveDate::from_ymd_opt(y, m, d).unwrap().and_hms_opt(0, 0, 0).unwrap())
}

/// A VCALENDAR around `body` (lines joined with CRLF), parsed over Oct to Dec 2026.
fn events(body: &[&str]) -> Vec<Event> {
    let text = ["BEGIN:VCALENDAR", "VERSION:2.0"]
        .iter()
        .chain(body)
        .chain(&["END:VCALENDAR"])
        .copied()
        .collect::<Vec<_>>();
    parse(&text.join("\r\n"), "acc", ME, utc(2026, 10, 1, 0, 0), utc(2027, 1, 1, 0, 0)).unwrap()
}

#[test]
fn unfolds_lines_and_unescapes_text() {
    let folded = "BEGIN:VCALENDAR\r\nSUMMARY:Planning with the\r\n  São Paulo team\r\nDESCRIPTION:One\\nTwo\\, three\\; \\\\end\r\n";
    let lines = lines::unfold(folded);
    assert_eq!(lines[1], "SUMMARY:Planning with the São Paulo team");
    let prop = lines::prop(&lines[2]).unwrap();
    assert_eq!(prop.text(), "One\nTwo, three; \\end");
    let quoted = lines::prop("ATTENDEE;CN=\"Silva: Ana\";PARTSTAT=ACCEPTED:mailto:ana@x.example").unwrap();
    assert_eq!((quoted.param("CN"), quoted.value.as_str()), (Some("Silva: Ana"), "mailto:ana@x.example"));
    assert!(parse("not ics", "a", "c", 0, 1).is_err());
}

#[test]
fn reads_tzid_utc_and_all_day_times() {
    let list = events(&[
        "BEGIN:VEVENT",
        "UID:ny",
        "DTSTART;TZID=America/New_York:20261006T100000",
        "DURATION:PT1H30M",
        "SUMMARY:NY",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:z",
        "DTSTART:20261007T120000Z",
        "DTEND:20261007T123000Z",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:day",
        "DTSTART;VALUE=DATE:20261012",
        "DTEND;VALUE=DATE:20261013",
        "SUMMARY:Holiday",
        "END:VEVENT",
    ]);
    let by = |uid: &str| list.iter().find(|e| e.ical_uid == uid).unwrap();
    assert_eq!((by("ny").start, by("ny").end), (utc(2026, 10, 6, 14, 0), utc(2026, 10, 6, 15, 30)));
    assert_eq!((by("z").start, by("z").end), (utc(2026, 10, 7, 12, 0), utc(2026, 10, 7, 12, 30)));
    let day = by("day");
    assert!(day.all_day && day.read_only);
    assert_eq!((day.start, day.end), (local(2026, 10, 12), local(2026, 10, 13)));
    assert_eq!(day.id, "day_20261012");
    assert_eq!(by("z").id, "z_20261007T120000Z");
    assert_eq!(by("z").recurring_event_id, None);
}

#[test]
fn expands_weekly_byday_with_until_and_exdate() {
    let list = events(&[
        "BEGIN:VEVENT",
        "UID:eng",
        "SUMMARY:Spanish",
        "DTSTART;TZID=America/Sao_Paulo:20261006T190000",
        "DTEND;TZID=America/Sao_Paulo:20261006T200000",
        "RRULE:FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20261022T220000Z",
        "EXDATE;TZID=America/Sao_Paulo:20261015T190000",
        "END:VEVENT",
    ]);
    let starts: Vec<i64> = list.iter().map(|e| e.start).collect();
    let at = |d| utc(2026, 10, d, 22, 0);
    assert_eq!(starts, vec![at(6), at(8), at(13), at(20), at(22)]);
    assert_eq!(list[0].recurring_event_id.as_deref(), Some("eng"));
    assert_eq!(list[0].recurrence, vec!["RRULE:FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20261022T220000Z".to_owned()]);
    assert_eq!(list[0].recurrence_text, "Tuesday and Thursday, until Oct 22");
}

#[test]
fn expands_monthly_ordinal_weekdays() {
    let list = events(&[
        "BEGIN:VEVENT",
        "UID:second",
        "DTSTART:20261013T150000Z",
        "DTEND:20261013T160000Z",
        "RRULE:FREQ=MONTHLY;BYDAY=2TU;COUNT=3",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:last",
        "DTSTART:20261030T150000Z",
        "RRULE:FREQ=MONTHLY;BYDAY=-1FR",
        "END:VEVENT",
    ]);
    let starts = |uid: &str| list.iter().filter(|e| e.ical_uid == uid).map(|e| e.start).collect::<Vec<_>>();
    assert_eq!(
        starts("second"),
        vec![utc(2026, 10, 13, 15, 0), utc(2026, 11, 10, 15, 0), utc(2026, 12, 8, 15, 0)]
    );
    assert_eq!(
        starts("last"),
        vec![utc(2026, 10, 30, 15, 0), utc(2026, 11, 27, 15, 0), utc(2026, 12, 25, 15, 0)]
    );
}

#[test]
fn recurrence_id_overrides_and_cancels_instances() {
    let list = events(&[
        "BEGIN:VEVENT",
        "UID:d",
        "SUMMARY:Daily",
        "DTSTART:20261006T100000Z",
        "DTEND:20261006T101500Z",
        "RRULE:FREQ=DAILY;COUNT=3",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:d",
        "RECURRENCE-ID:20261007T100000Z",
        "SUMMARY:Daily moved",
        "DTSTART:20261007T150000Z",
        "DTEND:20261007T151500Z",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:d",
        "RECURRENCE-ID:20261008T100000Z",
        "STATUS:CANCELLED",
        "DTSTART:20261008T100000Z",
        "END:VEVENT",
    ]);
    assert_eq!(list.len(), 2);
    let moved = &list[1];
    assert_eq!((moved.title.as_str(), moved.start), ("Daily moved", utc(2026, 10, 7, 15, 0)));
    assert_eq!(moved.id, "d_20261007T100000Z");
    assert_eq!(moved.recurring_event_id.as_deref(), Some("d"));
    assert_eq!(moved.recurrence_text, "Daily, 3 times");
}

#[test]
fn reads_meet_people_and_skips_alarms() {
    let list = events(&[
        "BEGIN:VEVENT",
        "UID:m",
        "DTSTART:20261006T100000Z",
        "DTEND:20261006T110000Z",
        "X-GOOGLE-CONFERENCE:https://meet.google.com/xkp-qwrt-tyu",
        "DESCRIPTION:Agenda",
        "ORGANIZER;CN=Camila Duarte:mailto:camila@trabalho.example",
        "ATTENDEE;CN=Camila Duarte;PARTSTAT=ACCEPTED:mailto:camila@trabalho.example",
        "ATTENDEE;CN=voce@trabalho.example;PARTSTAT=TENTATIVE;ROLE=OPT-PARTICIPANT:mailto:voce@trabalho.example",
        "ATTENDEE;CUTYPE=RESOURCE;CN=Ipanema room;PARTSTAT=ACCEPTED:mailto:room@resource.calendar.google.com",
        "BEGIN:VALARM",
        "ACTION:DISPLAY",
        "DESCRIPTION:This is an event reminder",
        "END:VALARM",
        "END:VEVENT",
        "BEGIN:VEVENT",
        "UID:l",
        "DTSTART:20261006T100000Z",
        "DESCRIPTION:Entrar: https://meet.google.com/abc-defg-hij?pli=1",
        "END:VEVENT",
    ]);
    let m = list.iter().find(|e| e.ical_uid == "m").unwrap();
    let meet = m.meet.as_ref().unwrap();
    assert_eq!((meet.code.as_str(), meet.source.as_str()), ("xkp-qwrt-tyu", "conferenceData"));
    assert_eq!(m.description, "Agenda");
    assert_eq!((m.my_response.as_str(), m.room.as_str()), ("tentative", "Ipanema room"));
    assert_eq!(m.attendees.len(), 2);
    assert!(m.attendees[0].organizer && m.attendees[1].is_self && m.attendees[1].optional);
    assert_eq!(m.organizer.display_name, "Camila Duarte");
    let l = list.iter().find(|e| e.ical_uid == "l").unwrap();
    assert_eq!(
        l.meet.as_ref().map(|m| (m.uri.as_str(), m.source.as_str())),
        Some(("https://meet.google.com/abc-defg-hij", "description"))
    );
    assert_eq!(l.my_response, "accepted");
    assert_eq!(meet_from_text("meet.google.com/abc-defg-hijk"), None);
}

#[test]
fn describes_recurrences_in_english() {
    let text = |rule: &str| describe(&[format!("RRULE:{rule}")], None);
    assert_eq!(text("FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR"), "Weekdays");
    assert_eq!(text("FREQ=WEEKLY;BYDAY=TU"), "Every Tuesday");
    assert_eq!(text("FREQ=WEEKLY;BYDAY=TU,TH"), "Tuesday and Thursday");
    assert_eq!(text("FREQ=WEEKLY;BYDAY=MO,WE,FR"), "Mon, Wed and Fri");
    assert_eq!(text("FREQ=DAILY"), "Daily");
    assert_eq!(text("FREQ=DAILY;INTERVAL=3"), "Every 3 days");
    assert_eq!(text("FREQ=WEEKLY;INTERVAL=2;BYDAY=TU"), "Every 2 weeks on Tuesday");
    assert_eq!(text("FREQ=MONTHLY;BYMONTHDAY=6"), "Monthly on day 6");
    assert_eq!(text("FREQ=MONTHLY;BYDAY=2TU"), "Monthly on the second Tuesday");
    assert_eq!(text("FREQ=MONTHLY;BYDAY=-1FR"), "Monthly on the last Friday");
    assert_eq!(text("FREQ=YEARLY;BYMONTH=10;BYMONTHDAY=6"), "Yearly on October 6");
    assert_eq!(text("FREQ=WEEKLY;BYDAY=TU;COUNT=5"), "Every Tuesday, 5 times");
    assert_eq!(text("FREQ=WEEKLY;BYDAY=TU;UNTIL=20261120"), "Every Tuesday, until Nov 20");
    assert_eq!(text("FREQ=HOURLY"), "Repeats");
    assert_eq!(describe(&[], None), "Repeats");
    let bare = NaiveDate::from_ymd_opt(2026, 10, 6);
    assert_eq!(describe(&["RRULE:FREQ=WEEKLY".into()], bare), "Every Tuesday");
    assert_eq!(describe(&["RRULE:FREQ=MONTHLY".into()], bare), "Monthly on day 6");
    assert_eq!(describe(&["RRULE:FREQ=YEARLY".into()], bare), "Yearly on October 6");
}

#[test]
fn checks_secret_ical_addresses() {
    assert!(valid_url(
        "https://calendar.google.com/calendar/ical/voce%40trabalho.example/private-0123abcdef/basic.ics"
    ));
    assert!(valid_url(
        "https://calendar.google.com/calendar/ical/c_abc123%40group.calendar.google.com/private-ff00/basic.ics"
    ));
    assert!(!valid_url("https://calendar.google.com/calendar/ical/voce%40trabalho.example/public/basic.ics"));
    assert!(!valid_url(
        "https://calendar.google.com/calendar/ical/voce%40trabalho.example/private-xyz/basic.ics"
    ));
    assert!(!valid_url(
        "http://calendar.google.com/calendar/ical/voce%40trabalho.example/private-0123/basic.ics"
    ));
    assert!(!valid_url("https://evil.example/calendar/ical/voce%40trabalho.example/private-0123/basic.ics"));
}
