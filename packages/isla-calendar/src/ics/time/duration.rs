//! iCalendar DURATION values.

use chrono::Duration;

/// Separates the date part from the time part.
const TIME: char = 'T';

/// `P1D`, `PT1H30M`, `-PT15M`, `P2W`.
pub fn duration(value: &str) -> Option<Duration> {
    let (sign, body) = signed(value.trim());
    let body = body.strip_prefix('P')?;
    let mut total = Duration::zero();
    let mut number = String::new();
    let mut in_time = false;
    for c in body.chars() {
        if c.is_ascii_digit() {
            number.push(c);
            continue;
        }
        if c == TIME {
            in_time = true;
            continue;
        }
        total += part(c, in_time, std::mem::take(&mut number).parse().ok()?)?;
    }
    Some(total * sign)
}

/// `n` of the unit `designator`, which must sit on its side of the `T`.
fn part(designator: char, in_time: bool, n: i64) -> Option<Duration> {
    Some(match (designator, in_time) {
        ('W', false) => Duration::weeks(n),
        ('D', false) => Duration::days(n),
        ('H', true) => Duration::hours(n),
        ('M', true) => Duration::minutes(n),
        ('S', true) => Duration::seconds(n),
        _ => return None,
    })
}

fn signed(value: &str) -> (i32, &str) {
    match value.strip_prefix('-') {
        Some(rest) => (-1, rest),
        None => (1, value.strip_prefix('+').unwrap_or(value)),
    }
}
