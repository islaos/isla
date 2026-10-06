//! Splitting a recurring series at an instance ("this and following"):
//! the old series ends with `UNTIL` just before it, the new one keeps the
//! rules with what is left of a `COUNT`.

use chrono::{Duration, Local, TimeZone, Utc};

/// The rules with every RRULE ending one second before `instance_start`
/// (UTC basic format, or the day before as a date for an all-day series);
/// a prior `COUNT` or `UNTIL` is replaced. EXDATE and RDATE stay.
pub fn end_before(rules: &[String], instance_start: i64, all_day: bool) -> Vec<String> {
    let until = if all_day {
        let day = Local.timestamp_millis_opt(instance_start).single().unwrap_or_default().date_naive();
        (day - Duration::days(1)).format("%Y%m%d").to_string()
    } else {
        let last = Utc.timestamp_millis_opt(instance_start - 1000).single().unwrap_or_default();
        last.format("%Y%m%dT%H%M%SZ").to_string()
    };
    rewrite(rules, |parts| {
        parts.retain(|part| !is_key(part, "COUNT") && !is_key(part, "UNTIL"));
        parts.push(format!("UNTIL={until}"));
    })
}

/// The rules for the series that continues from the split instance: a
/// `COUNT` loses the `consumed` instances the old series kept.
pub fn continue_after(rules: &[String], consumed: usize) -> Vec<String> {
    rewrite(rules, |parts| {
        for part in parts.iter_mut() {
            if let Some(count) = part.strip_prefix("COUNT=").and_then(|n| n.parse::<usize>().ok()) {
                *part = format!("COUNT={}", count.saturating_sub(consumed).max(1));
            }
        }
    })
}

/// Whether a series ends after a number of instances.
pub fn has_count(rules: &[String]) -> bool {
    rules
        .iter()
        .any(|rule| rule.starts_with("RRULE:") && rule.split([':', ';']).any(|part| is_key(part, "COUNT")))
}

fn is_key(part: &str, key: &str) -> bool {
    part.split_once('=').is_some_and(|(name, _)| name.eq_ignore_ascii_case(key))
}

/// Applies `change` to the `;` separated parts of every RRULE line.
fn rewrite(rules: &[String], change: impl Fn(&mut Vec<String>)) -> Vec<String> {
    rules
        .iter()
        .map(|rule| match rule.strip_prefix("RRULE:") {
            Some(body) => {
                let mut parts: Vec<String> =
                    body.split(';').filter(|p| !p.is_empty()).map(str::to_owned).collect();
                change(&mut parts);
                format!("RRULE:{}", parts.join(";"))
            }
            None => rule.clone(),
        })
        .collect()
}
