//! Tests of the recurrence texts and the secret address check.

use chrono::NaiveDate;

use crate::ics::{describe, valid_url};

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
