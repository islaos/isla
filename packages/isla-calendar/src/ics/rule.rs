//! RRULE parsing and expansion (RFC 5545 3.3.10): FREQ DAILY, WEEKLY,
//! MONTHLY, YEARLY with INTERVAL, COUNT, UNTIL, BYDAY (ordinals too),
//! BYMONTHDAY and BYMONTH, over wall-clock times of the event's zone.

use chrono::{Datelike, Days, Months, NaiveDate, NaiveDateTime, Weekday};

/// Periods walked at most, so a broken rule cannot spin forever.
const MAX_PERIODS: u32 = 20_000;
/// Occurrences produced at most per rule.
const MAX_OCCURRENCES: usize = 5_000;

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

/// Every occurrence of `rule` from `start` (inclusive) whose start is
/// before `limit_ms`, honouring COUNT and UNTIL. `to_ms` converts a wall
/// time of the event's zone to Unix ms.
pub fn expand(
    rule: &Rule,
    start: NaiveDateTime,
    to_ms: &dyn Fn(NaiveDateTime) -> i64,
    limit_ms: i64,
) -> Vec<NaiveDateTime> {
    let until_ms = rule.until.map(|until| match until {
        Until::Date(date) => to_ms(date.and_hms_opt(23, 59, 59).unwrap_or_default()),
        Until::Utc(time) => time.and_utc().timestamp_millis(),
        Until::Local(time) => to_ms(time),
    });
    let mut out = Vec::new();
    for k in 0..MAX_PERIODS {
        let Some((period_start, dates)) = period(rule, start, k) else { break };
        if to_ms(period_start.and_time(start.time())) >= limit_ms {
            break;
        }
        for date in dates {
            let at = date.and_time(start.time());
            if at < start {
                continue;
            }
            let ms = to_ms(at);
            let counted_out = rule.count.is_some_and(|count| out.len() >= count as usize);
            if counted_out || until_ms.is_some_and(|until| ms > until) || out.len() >= MAX_OCCURRENCES {
                return out;
            }
            if ms >= limit_ms {
                return out;
            }
            out.push(at);
        }
    }
    out
}

/// The `k`th period: its first day and its candidate dates, sorted.
fn period(rule: &Rule, start: NaiveDateTime, k: u32) -> Option<(NaiveDate, Vec<NaiveDate>)> {
    let step = k.checked_mul(rule.interval)?;
    let day = start.date();
    let (first, mut dates) = match rule.freq {
        Freq::Daily => {
            let date = day.checked_add_days(Days::new(step.into()))?;
            (date, if day_matches(rule, date) { vec![date] } else { vec![] })
        }
        Freq::Weekly => {
            let monday = day.checked_sub_days(Days::new(day.weekday().num_days_from_monday().into()))?;
            let monday = monday.checked_add_days(Days::new(u64::from(step) * 7))?;
            (monday, week_days(rule, day.weekday(), monday))
        }
        Freq::Monthly => {
            let first = day.with_day(1)?.checked_add_months(Months::new(step))?;
            (first, month_days(rule, first, day.day()))
        }
        Freq::Yearly => {
            let first = NaiveDate::from_ymd_opt(day.year().checked_add(i32::try_from(step).ok()?)?, 1, 1)?;
            (first, year_days(rule, first, day))
        }
    };
    dates.sort();
    dates.dedup();
    Some((first, dates))
}

/// Filters for DAILY: BYMONTH, BYMONTHDAY, BYDAY (weekdays only).
fn day_matches(rule: &Rule, date: NaiveDate) -> bool {
    let month_ok = rule.by_month.is_empty() || rule.by_month.contains(&date.month());
    let day_ok =
        rule.by_month_day.is_empty() || rule.by_month_day.iter().any(|d| resolve_day(date, *d) == Some(date));
    let weekday_ok = rule.by_day.is_empty() || rule.by_day.iter().any(|(_, wd)| *wd == date.weekday());
    month_ok && day_ok && weekday_ok
}

fn week_days(rule: &Rule, default: Weekday, monday: NaiveDate) -> Vec<NaiveDate> {
    let days: Vec<Weekday> =
        if rule.by_day.is_empty() { vec![default] } else { rule.by_day.iter().map(|(_, wd)| *wd).collect() };
    days.iter()
        .filter_map(|wd| monday.checked_add_days(Days::new(wd.num_days_from_monday().into())))
        .filter(|date| rule.by_month.is_empty() || rule.by_month.contains(&date.month()))
        .collect()
}

/// Candidate days of the month starting at `first`.
fn month_days(rule: &Rule, first: NaiveDate, default_day: u32) -> Vec<NaiveDate> {
    if !rule.by_month.is_empty() && !rule.by_month.contains(&first.month()) {
        return vec![];
    }
    if !rule.by_month_day.is_empty() {
        return rule
            .by_month_day
            .iter()
            .filter_map(|d| resolve_day(first, *d))
            .filter(|date| rule.by_day.is_empty() || rule.by_day.iter().any(|(_, wd)| *wd == date.weekday()))
            .collect();
    }
    if !rule.by_day.is_empty() {
        return rule.by_day.iter().flat_map(|(n, wd)| nth_weekdays(first, *n, *wd)).collect();
    }
    first.with_day(default_day).into_iter().collect()
}

fn year_days(rule: &Rule, first: NaiveDate, start: NaiveDate) -> Vec<NaiveDate> {
    let months = if rule.by_month.is_empty() { vec![start.month()] } else { rule.by_month.clone() };
    months
        .iter()
        .filter_map(|m| first.with_month(*m))
        .flat_map(|month| month_days(&Rule { by_month: vec![], ..rule.clone() }, month, start.day()))
        .collect()
}

/// Day `d` of the month of `in_month` (negative counts from the end).
fn resolve_day(in_month: NaiveDate, d: i32) -> Option<NaiveDate> {
    let first = in_month.with_day(1)?;
    if d > 0 {
        return first.with_day(d as u32);
    }
    let next = first.checked_add_months(Months::new(1))?;
    let back = next.checked_sub_days(Days::new(u64::from(d.unsigned_abs())))?;
    (back.month() == first.month()).then_some(back)
}

/// The `n`th `wd` of the month (`0` = all of them, negative from the end).
fn nth_weekdays(first: NaiveDate, n: i32, wd: Weekday) -> Vec<NaiveDate> {
    let all: Vec<NaiveDate> =
        first.iter_days().take_while(|d| d.month() == first.month()).filter(|d| d.weekday() == wd).collect();
    match n {
        0 => all,
        n if n > 0 => all.get(n as usize - 1).copied().into_iter().collect(),
        n => all
            .len()
            .checked_sub(n.unsigned_abs() as usize)
            .and_then(|i| all.get(i).copied())
            .into_iter()
            .collect(),
    }
}
