//! One VEVENT read into a series template: its times, rules, exceptions and
//! the protocol Event fields (people, Meet link, status), read only.

use chrono::{Duration, NaiveDateTime};

use super::lines::Prop;
use super::people::{meet, person};
use super::time::{self, When};
use crate::model::{Attendee, Event, Organizer, Reminders};

pub struct Vevent {
    pub uid: String,
    pub start: When,
    /// End minus start, in wall time.
    pub length: Duration,
    pub rrules: Vec<String>,
    pub exdates: Vec<When>,
    pub recurrence_id: Option<When>,
    pub cancelled: bool,
    /// Every field but `id`, `start`, `end` and the recurrence ones.
    pub template: Event,
}

impl Vevent {
    /// `None` without UID or DTSTART. `me` is the calendar id (the account
    /// email for the primary calendar), matched against the attendees.
    pub fn read(props: &[Prop], account: &str, calendar: &str) -> Option<Vevent> {
        let get = |name: &str| props.iter().find(|p| p.name == name);
        let start = time::when(get("DTSTART")?)?;
        let length = match (get("DTEND").and_then(time::when), get("DURATION")) {
            (Some(end), _) => end.naive - start.naive,
            (None, Some(d)) => time::duration(&d.value).unwrap_or_default(),
            (None, None) if start.date => Duration::days(1),
            (None, None) => Duration::zero(),
        };
        let status = get("STATUS").map(|p| p.value.trim().to_ascii_lowercase()).unwrap_or_default();
        Some(Vevent {
            uid: get("UID")?.text(),
            start,
            length,
            rrules: props
                .iter()
                .filter(|p| p.name == "RRULE")
                .map(|p| format!("RRULE:{}", p.value))
                .collect(),
            exdates: props.iter().filter(|p| p.name == "EXDATE").flat_map(time::whens).collect(),
            recurrence_id: get("RECURRENCE-ID").and_then(time::when),
            cancelled: status == "cancelled",
            template: template(props, account, calendar, &status, start.date),
        })
    }

    /// The wall-time end of an instance starting at `at`.
    pub fn end_of(&self, at: NaiveDateTime) -> NaiveDateTime {
        at + self.length
    }
}

fn template(props: &[Prop], account: &str, me: &str, status: &str, all_day: bool) -> Event {
    let text = |name: &str| props.iter().find(|p| p.name == name).map(Prop::text).unwrap_or_default();
    let (location, description) = (text("LOCATION"), text("DESCRIPTION"));
    let organizer = props.iter().find(|p| p.name == "ORGANIZER").map(|p| person(p, me)).unwrap_or_default();
    let organizer = Organizer {
        email: organizer.email,
        display_name: organizer.display_name,
        is_self: organizer.is_self,
    };
    let mut room = String::new();
    let attendees: Vec<Attendee> = props
        .iter()
        .filter(|p| p.name == "ATTENDEE")
        .filter_map(|p| {
            if p.param("CUTYPE")
                .is_some_and(|c| c.eq_ignore_ascii_case("RESOURCE") || c.eq_ignore_ascii_case("ROOM"))
            {
                room = p.param("CN").unwrap_or_default().to_owned();
                return None;
            }
            let mut a = person(p, me);
            a.organizer = !organizer.email.is_empty() && a.email.eq_ignore_ascii_case(&organizer.email);
            Some(a)
        })
        .collect();
    let my_response =
        attendees.iter().find(|a| a.is_self).map_or("accepted".to_owned(), |a| a.response_status.clone());
    Event {
        ical_uid: text("UID"),
        calendar: me.to_owned(),
        account: account.to_owned(),
        title: text("SUMMARY"),
        all_day,
        status: if status.is_empty() { "confirmed".to_owned() } else { status.to_owned() },
        transparency: if text("TRANSP").eq_ignore_ascii_case("TRANSPARENT") {
            "transparent"
        } else {
            "opaque"
        }
        .to_owned(),
        event_type: "default".to_owned(),
        meet: meet(props, &location, &description),
        location,
        room,
        description,
        html_link: text("URL"),
        organizer,
        attendees,
        my_response,
        reminders: Reminders { use_default: true, overrides: vec![] },
        read_only: true,
        ..Event::default()
    }
}
