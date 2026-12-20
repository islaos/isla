//! Tests of the recurrence expansion: weekly, monthly ordinals, overrides.

use super::{events, utc};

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
