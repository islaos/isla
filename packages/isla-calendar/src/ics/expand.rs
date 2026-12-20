//! RRULE expansion: the occurrences of a parsed rule, period by period.

use chrono::{Datelike, Days, Months, NaiveDate, NaiveDateTime};

use super::days::{day_matches, month_days, week_days, year_days};
use super::rule::{Freq, Rule, Until};

/// Periods walked at most, so a broken rule cannot spin forever.
const MAX_PERIODS: u32 = 20_000;
/// Occurrences produced at most per rule.
const MAX_OCCURRENCES: usize = 5_000;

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
