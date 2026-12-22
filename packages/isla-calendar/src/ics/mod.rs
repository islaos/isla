//! ICS (iCalendar) parsing for the view-only fallback (calendar-final SPEC
//! 8.5): VEVENT, RRULE, EXDATE, RECURRENCE-ID, X-GOOGLE-CONFERENCE.

mod days;
mod event;
mod expand;
mod lines;
mod meet;
mod people;
pub mod rule;
mod series;
mod text;
pub mod time;

#[cfg(test)]
mod tests;

use crate::model::Event;
use event::Vevent;
pub use meet::{meet_from_text, valid_url};
pub use text::describe;

/// The instances of `text`'s events overlapping `[from, to)` (Unix ms),
/// sorted by start, every one `readOnly`. `calendar` is the calendar id;
/// for the primary calendar that is the account email, matched against the
/// attendees for `myResponse`.
pub fn parse(text: &str, account: &str, calendar: &str, from: i64, to: i64) -> anyhow::Result<Vec<Event>> {
    let vevents: Vec<Vevent> =
        lines::vevents(text)?.iter().filter_map(|props| Vevent::read(props, account, calendar)).collect();
    let mut out = series::instances(&vevents, to);
    out.retain(|e| e.start < to && (e.end > from || (e.end == e.start && e.start >= from)));
    out.sort_by(|a, b| (a.start, !a.all_day, &a.id).cmp(&(b.start, !b.all_day, &b.id)));
    Ok(out)
}
