//! English recurrence descriptions ("Weekdays", "Every Tuesday", "Monthly
//! on day 6", "Monthly on the second Tuesday", ", until Nov 20"...).

use chrono::{Datelike, Days, NaiveDate, Weekday};

use super::rule::{self, Freq, Rule, Until};

const WEEKDAYS: [Weekday; 5] = [Weekday::Mon, Weekday::Tue, Weekday::Wed, Weekday::Thu, Weekday::Fri];
const ORDINALS: [&str; 5] = ["first", "second", "third", "fourth", "fifth"];

/// The text of a series' rules ("Repeats" when they cannot be described);
/// `start` (the series' first day) fills in what a bare rule leaves
/// implicit (the weekday, the day of the month).
pub fn describe(rules: &[String], start: Option<NaiveDate>) -> String {
    let parsed: Vec<Rule> =
        rules.iter().filter(|l| l.starts_with("RRULE:")).filter_map(|l| rule::parse(l)).collect();
    match parsed.as_slice() {
        [rule] => base(rule, start).map_or_else(|| "Repeats".to_owned(), |text| text + &suffix(rule)),
        _ => "Repeats".to_owned(),
    }
}

fn base(rule: &Rule, start: Option<NaiveDate>) -> Option<String> {
    let n = rule.interval;
    match rule.freq {
        Freq::Daily if rule.by_day.is_empty() && rule.by_month_day.is_empty() && rule.by_month.is_empty() => {
            Some(if n == 1 { "Daily".to_owned() } else { format!("Every {n} days") })
        }
        Freq::Daily => None,
        Freq::Weekly => weekly(rule, start),
        Freq::Monthly => {
            let what = month_part(rule, start)?;
            Some(if n == 1 { format!("Monthly on {what}") } else { format!("Every {n} months on {what}") })
        }
        Freq::Yearly => {
            let what = year_part(rule, start)?;
            Some(if n == 1 { format!("Yearly on {what}") } else { format!("Every {n} years on {what}") })
        }
    }
}

fn weekly(rule: &Rule, start: Option<NaiveDate>) -> Option<String> {
    if rule.by_day.iter().any(|(ordinal, _)| *ordinal != 0) || !rule.by_month.is_empty() {
        return None;
    }
    let mut days: Vec<Weekday> = rule.by_day.iter().map(|(_, wd)| *wd).collect();
    if days.is_empty() {
        days.push(start?.weekday());
    }
    days.sort_by_key(Weekday::num_days_from_monday);
    days.dedup();
    if rule.interval > 1 {
        return Some(format!("Every {} weeks on {}", rule.interval, day_list(&days)));
    }
    Some(match days.len() {
        7 => "Daily".to_owned(),
        5 if days == WEEKDAYS => "Weekdays".to_owned(),
        1 => format!("Every {}", day_name(days[0], "%A")),
        _ => day_list(&days),
    })
}

/// "Tuesday", "Tuesday and Thursday", "Mon, Wed and Fri".
fn day_list(days: &[Weekday]) -> String {
    let format = if days.len() > 2 { "%a" } else { "%A" };
    let names: Vec<String> = days.iter().map(|d| day_name(*d, format)).collect();
    match names.split_last() {
        Some((last, [])) => last.clone(),
        Some((last, rest)) => format!("{} and {last}", rest.join(", ")),
        None => String::new(),
    }
}

/// "day 6", "the last day", "the second Tuesday", "the last Friday".
fn month_part(rule: &Rule, start: Option<NaiveDate>) -> Option<String> {
    match (rule.by_month_day.as_slice(), rule.by_day.as_slice()) {
        ([], []) => Some(format!("day {}", start?.day())),
        ([-1], []) => Some("the last day".to_owned()),
        ([d], []) if *d > 0 => Some(format!("day {d}")),
        ([], [(k, wd)]) if *k == -1 => Some(format!("the last {}", day_name(*wd, "%A"))),
        ([], [(k, wd)]) if (1..=5).contains(k) => {
            Some(format!("the {} {}", ORDINALS[*k as usize - 1], day_name(*wd, "%A")))
        }
        _ => None,
    }
}

/// "October 6".
fn year_part(rule: &Rule, start: Option<NaiveDate>) -> Option<String> {
    let month = match rule.by_month.as_slice() {
        [m] => *m,
        [] => start?.month(),
        _ => return None,
    };
    let day = match (rule.by_month_day.as_slice(), rule.by_day.is_empty()) {
        ([d], true) if *d > 0 => *d as u32,
        ([], true) => start?.day(),
        _ => return None,
    };
    // A leap year, so February 29 has a name too.
    Some(NaiveDate::from_ymd_opt(2024, month, day)?.format("%B %-d").to_string())
}

/// ", 5 times" or ", until Nov 20".
fn suffix(rule: &Rule) -> String {
    let until = match rule.until {
        Some(Until::Date(d)) => Some(d),
        Some(Until::Utc(t)) => Some(t.and_utc().with_timezone(&chrono::Local).date_naive()),
        Some(Until::Local(t)) => Some(t.date()),
        None => None,
    };
    match (rule.count, until) {
        (Some(n), _) => format!(", {n} times"),
        (None, Some(d)) => format!(", until {}", d.format("%b %-d")),
        _ => String::new(),
    }
}

/// chrono's English name of `wd` (`%A` full, `%a` short).
fn day_name(wd: Weekday, format: &str) -> String {
    // 2024-01-01 is a Monday.
    let monday = NaiveDate::from_ymd_opt(2024, 1, 1).unwrap_or_default();
    let day = monday.checked_add_days(Days::new(wd.num_days_from_monday().into())).unwrap_or(monday);
    day.format(format).to_string()
}
