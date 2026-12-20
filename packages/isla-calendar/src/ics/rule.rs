//! RRULE parsing and expansion (RFC 5545 3.3.10): FREQ DAILY, WEEKLY,
//! MONTHLY, YEARLY with INTERVAL, COUNT, UNTIL, BYDAY (ordinals too),
//! BYMONTHDAY and BYMONTH, over wall-clock times of the event's zone.

use chrono::{NaiveDate, NaiveDateTime, Weekday};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Freq {
    Daily,
    Weekly,
    Monthly,
    Yearly,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Until {
    /// A date: occurrences on that day or before.
    Date(NaiveDate),
    /// A UTC time (`...Z`).
    Utc(NaiveDateTime),
    /// A floating time, in the event's zone.
    Local(NaiveDateTime),
}

#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Rule {
    pub freq: Freq,
    pub interval: u32,
    pub count: Option<u32>,
    pub until: Option<Until>,
    /// (ordinal, weekday); ordinal 0 = every such weekday.
    pub by_day: Vec<(i32, Weekday)>,
    pub by_month_day: Vec<i32>,
    pub by_month: Vec<u32>,
}

/// Parses `RRULE:FREQ=...` (the `RRULE:` prefix is optional); `None` for
/// other lines or unsupported frequencies.
pub fn parse(line: &str) -> Option<Rule> {
    let body = line.strip_prefix("RRULE:").unwrap_or(line);
    let mut rule = Rule {
        freq: Freq::Daily,
        interval: 1,
        count: None,
        until: None,
        by_day: vec![],
        by_month_day: vec![],
        by_month: vec![],
    };
    let mut freq = None;
    for part in body.split(';') {
        let (key, value) = part.split_once('=')?;
        match key.to_ascii_uppercase().as_str() {
            "FREQ" => freq = parse_freq(value),
            "INTERVAL" => rule.interval = value.parse().ok().filter(|n| *n > 0)?,
            "COUNT" => rule.count = value.parse().ok(),
            "UNTIL" => rule.until = parse_until(value),
            "BYDAY" => rule.by_day = value.split(',').filter_map(parse_day).collect(),
            "BYMONTHDAY" => rule.by_month_day = value.split(',').filter_map(|v| v.parse().ok()).collect(),
            "BYMONTH" => rule.by_month = value.split(',').filter_map(|v| v.parse().ok()).collect(),
            _ => {}
        }
    }
    rule.freq = freq?;
    Some(rule)
}

fn parse_freq(value: &str) -> Option<Freq> {
    match value.to_ascii_uppercase().as_str() {
        "DAILY" => Some(Freq::Daily),
        "WEEKLY" => Some(Freq::Weekly),
        "MONTHLY" => Some(Freq::Monthly),
        "YEARLY" => Some(Freq::Yearly),
        _ => None,
    }
}

fn parse_until(value: &str) -> Option<Until> {
    if value.len() == 8 {
        return NaiveDate::parse_from_str(value, "%Y%m%d").ok().map(Until::Date);
    }
    let (body, utc) = match value.strip_suffix('Z') {
        Some(body) => (body, true),
        None => (value, false),
    };
    let time = NaiveDateTime::parse_from_str(body, "%Y%m%dT%H%M%S").ok()?;
    Some(if utc { Until::Utc(time) } else { Until::Local(time) })
}

/// `2TU`, `-1FR`, `MO`.
pub fn parse_day(value: &str) -> Option<(i32, Weekday)> {
    let value = value.trim();
    let split = value.len().checked_sub(2)?;
    let (ordinal, day) = value.split_at(split);
    let weekday = match day.to_ascii_uppercase().as_str() {
        "MO" => Weekday::Mon,
        "TU" => Weekday::Tue,
        "WE" => Weekday::Wed,
        "TH" => Weekday::Thu,
        "FR" => Weekday::Fri,
        "SA" => Weekday::Sat,
        "SU" => Weekday::Sun,
        _ => return None,
    };
    let ordinal = if ordinal.is_empty() { 0 } else { ordinal.trim_start_matches('+').parse().ok()? };
    Some((ordinal, weekday))
}

pub use super::expand::expand;
