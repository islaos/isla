//! The people and the Meet link of a VEVENT: ORGANIZER and ATTENDEE
//! lines, and the conference link out of the event's text properties.

use super::lines::Prop;
use super::meet::meet_from_text;
use crate::model::{Attendee, Organizer};

/// X-GOOGLE-CONFERENCE first, then a link in LOCATION, then DESCRIPTION.
pub(super) fn meet(props: &[Prop], location: &str, description: &str) -> Option<crate::model::Meet> {
    let conference = props.iter().find(|p| p.name == "X-GOOGLE-CONFERENCE").map(|p| p.value.as_str());
    [(conference.unwrap_or_default(), "conferenceData"), (location, "location"), (description, "description")]
        .into_iter()
        .find_map(|(text, source)| {
            meet_from_text(text).map(|m| crate::model::Meet { source: source.to_owned(), ..m })
        })
}

pub(super) struct People {
    pub organizer: Organizer,
    /// The people only: a room among the ATTENDEEs is `room`.
    pub attendees: Vec<Attendee>,
    pub room: String,
    /// `me`'s answer, "accepted" when `me` is not listed.
    pub my_response: String,
}

pub(super) fn people(props: &[Prop], me: &str) -> People {
    let organizer = organizer(props, me);
    let (rooms, listed): (Vec<&Prop>, Vec<&Prop>) =
        props.iter().filter(|p| p.name == "ATTENDEE").partition(|p| is_room(p));
    let room = rooms.last().and_then(|p| p.param("CN")).unwrap_or_default().to_owned();
    let attendees: Vec<Attendee> = listed.into_iter().map(|p| attendee(p, me, &organizer.email)).collect();
    let my_response =
        attendees.iter().find(|a| a.is_self).map_or("accepted".to_owned(), |a| a.response_status.clone());
    People { organizer, attendees, room, my_response }
}

fn organizer(props: &[Prop], me: &str) -> Organizer {
    let found = props.iter().find(|p| p.name == "ORGANIZER").map(|p| person(p, me)).unwrap_or_default();
    Organizer { email: found.email, display_name: found.display_name, is_self: found.is_self }
}

fn is_room(prop: &Prop) -> bool {
    prop.param("CUTYPE").is_some_and(|c| c.eq_ignore_ascii_case("RESOURCE") || c.eq_ignore_ascii_case("ROOM"))
}

fn attendee(prop: &Prop, me: &str, organizer: &str) -> Attendee {
    let mut a = person(prop, me);
    a.organizer = !organizer.is_empty() && a.email.eq_ignore_ascii_case(organizer);
    a
}

/// ORGANIZER / ATTENDEE: `CN`, `mailto:`, `PARTSTAT`, `ROLE`.
fn person(prop: &Prop, me: &str) -> Attendee {
    let email = prop.value.trim();
    let email =
        email.strip_prefix("mailto:").or_else(|| email.strip_prefix("MAILTO:")).unwrap_or(email).to_owned();
    let response_status = match prop.param("PARTSTAT").map(str::to_ascii_uppercase).as_deref() {
        Some("ACCEPTED") => "accepted",
        Some("DECLINED") => "declined",
        Some("TENTATIVE") => "tentative",
        _ => "needsAction",
    };
    Attendee {
        is_self: !me.is_empty() && email.eq_ignore_ascii_case(me),
        display_name: prop
            .param("CN")
            .filter(|cn| !cn.eq_ignore_ascii_case(&email))
            .unwrap_or_default()
            .to_owned(),
        email,
        response_status: response_status.to_owned(),
        organizer: false,
        optional: prop.param("ROLE").is_some_and(|r| r.eq_ignore_ascii_case("OPT-PARTICIPANT")),
        comment: String::new(),
    }
}
