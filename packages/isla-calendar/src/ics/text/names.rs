//! English names of weekdays and lists of them.

use chrono::{Days, NaiveDate, Weekday};

/// "Tuesday", "Tuesday and Thursday", "Mon, Wed and Fri".
pub(super) fn day_list(days: &[Weekday]) -> String {
    let format = if days.len() > 2 { "%a" } else { "%A" };
    let names: Vec<String> = days.iter().map(|d| day_name(*d, format)).collect();
    match names.split_last() {
        Some((last, [])) => last.clone(),
        Some((last, rest)) => format!("{} and {last}", rest.join(", ")),
        None => String::new(),
    }
}

/// chrono's English name of `wd` (`%A` full, `%a` short).
pub(super) fn day_name(wd: Weekday, format: &str) -> String {
    // 2024-01-01 is a Monday.
    let monday = NaiveDate::from_ymd_opt(2024, 1, 1).unwrap_or_default();
    let day = monday.checked_add_days(Days::new(wd.num_days_from_monday().into())).unwrap_or(monday);
    day.format(format).to_string()
}
