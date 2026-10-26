//! Local time the way the island's JavaScript sees it (Qt 6.11's V4 Date):
//! the local day of an instant, a day's start and whole days added in wall
//! time, DST gaps and folds resolved as V4 resolves them.

use chrono::{DateTime, Datelike, Local, Offset, TimeZone};
use chrono_tz::Tz;

pub const DAY: i64 = 86_400_000;
pub const MIN: i64 = 60_000;

/// The system zone (the island's), or a named one (tests).
pub struct Zone {
    tz: Option<Tz>,
    /// V4's `localTZA`: the zone's current standard offset, in ms.
    tza: i64,
}

impl Zone {
    pub fn local() -> Zone {
        Zone::with(None)
    }

    #[cfg(test)]
    pub fn named(tz: Tz) -> Zone {
        Zone::with(Some(tz))
    }

    /// The standard offset is the smaller of this year's January and July
    /// ones (DST adds to it), like glibc's `timezone` for usual zones.
    fn with(tz: Option<Tz>) -> Zone {
        let mut zone = Zone { tz, tza: 0 };
        let year = chrono::Utc::now().year();
        let at = |month| {
            chrono::NaiveDate::from_ymd_opt(year, month, 1)
                .map_or(0, |d| d.and_time(chrono::NaiveTime::MIN).and_utc().timestamp_millis())
        };
        zone.tza = zone.offset(at(1)).min(zone.offset(at(7)));
        zone
    }

    /// The zone's offset from UTC at the instant `t`, in ms.
    fn offset(&self, t: i64) -> i64 {
        let Some(utc) = DateTime::from_timestamp_millis(t) else { return 0 };
        let naive = utc.naive_utc();
        let seconds = match self.tz {
            Some(tz) => tz.offset_from_utc_datetime(&naive).fix().local_minus_utc(),
            None => Local.offset_from_utc_datetime(&naive).fix().local_minus_utc(),
        };
        i64::from(seconds) * 1000
    }

    /// V4's `LocalTime(t)`: wall time in ms since the epoch's wall midnight.
    fn wall(&self, t: i64) -> i64 {
        t + self.offset(t)
    }

    /// V4's `UTC(t)`: the instant of a wall time, probing the offset at
    /// the wall time read as standard time.
    fn instant(&self, wall: i64) -> i64 {
        wall - self.offset(wall - self.tza)
    }

    /// The local day number of `t` (`getFullYear`, `getMonth`, `getDate`).
    pub fn day_of(&self, t: i64) -> i64 {
        self.wall(t).div_euclid(DAY)
    }

    /// `Dates.dayStart`: `setHours(0, 0, 0, 0)`.
    pub fn day_start(&self, t: i64) -> i64 {
        self.start_of_day(self.day_of(t))
    }

    /// `day_start` of the local day number `day` (`day_of`'s numbers).
    pub fn start_of_day(&self, day: i64) -> i64 {
        self.instant(day * DAY)
    }

    /// `Dates.addDays`: `setDate(getDate() + n)`, the wall time kept.
    pub fn add_days(&self, t: i64, n: i64) -> i64 {
        self.instant(self.wall(t) + n * DAY)
    }

    /// The first whole minute after `now` whose local day is not `now`'s:
    /// when Clock's minute turns the island's day.
    pub fn next_day_turn(&self, now: i64) -> i64 {
        let today = self.day_of(now - now.rem_euclid(MIN));
        let guess = self.instant((today + 1) * DAY);
        let mut t = guess - guess.rem_euclid(MIN);
        while self.day_of(t) <= today {
            t += MIN;
        }
        while t - MIN > now && self.day_of(t - MIN) > today {
            t -= MIN;
        }
        t
    }
}
