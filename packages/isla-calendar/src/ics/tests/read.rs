//! Tests of the line reader and of the times (TZID, UTC, all day).

use super::{events, local, utc};
use crate::ics::{lines, parse};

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
