//! RRULE candidate days inside one period: BYDAY, BYMONTHDAY and BYMONTH filters.

use chrono::{Datelike, Days, Months, NaiveDate, Weekday};

use super::rule::Rule;

/// Filters for DAILY: BYMONTH, BYMONTHDAY, BYDAY (weekdays only).
pub(super) fn day_matches(rule: &Rule, date: NaiveDate) -> bool {
    let month_ok = rule.by_month.is_empty() || rule.by_month.contains(&date.month());
    let day_ok =
        rule.by_month_day.is_empty() || rule.by_month_day.iter().any(|d| resolve_day(date, *d) == Some(date));
    let weekday_ok = rule.by_day.is_empty() || rule.by_day.iter().any(|(_, wd)| *wd == date.weekday());
    month_ok && day_ok && weekday_ok
}

pub(super) fn week_days(rule: &Rule, default: Weekday, monday: NaiveDate) -> Vec<NaiveDate> {
    let days: Vec<Weekday> =
        if rule.by_day.is_empty() { vec![default] } else { rule.by_day.iter().map(|(_, wd)| *wd).collect() };
    days.iter()
        .filter_map(|wd| monday.checked_add_days(Days::new(wd.num_days_from_monday().into())))
        .filter(|date| rule.by_month.is_empty() || rule.by_month.contains(&date.month()))
        .collect()
}

/// Candidate days of the month starting at `first`.
pub(super) fn month_days(rule: &Rule, first: NaiveDate, default_day: u32) -> Vec<NaiveDate> {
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

pub(super) fn year_days(rule: &Rule, first: NaiveDate, start: NaiveDate) -> Vec<NaiveDate> {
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
