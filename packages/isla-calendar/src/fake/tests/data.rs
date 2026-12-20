//! Tests of what the fixture shows and what the search finds.

use chrono::NaiveDate;
use serde_json::json;

use super::{PERSONAL, WORK, req, world};
use crate::fake::fixture::at_minute;
use crate::fake::reads;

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
fn search_folds_case_and_accents() {
    let mut s = world();
    let (result, _) = reads::search(&mut s, &req(json!({"id": 1, "cmd": "search", "q": "KATIA"}))).unwrap();
    assert_eq!(result["events"][0]["title"], "Dentist, Dr. Kátia");
    let (result, _) =
        reads::search(&mut s, &req(json!({"id": 1, "cmd": "search", "q": "fernanda"}))).unwrap();
    assert_eq!(result["events"][0]["id"], "ev102");
}
