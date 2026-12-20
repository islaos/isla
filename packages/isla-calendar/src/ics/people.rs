//! The people and the Meet link of a VEVENT: ORGANIZER and ATTENDEE
//! lines, and the conference link out of the event's text properties.

use super::lines::Prop;
use super::meet::meet_from_text;
use crate::model::Attendee;

/// X-GOOGLE-CONFERENCE first, then a link in LOCATION, then DESCRIPTION.
pub(super) fn meet(props: &[Prop], location: &str, description: &str) -> Option<crate::model::Meet> {
    let conference = props.iter().find(|p| p.name == "X-GOOGLE-CONFERENCE").map(|p| p.value.as_str());
    [(conference.unwrap_or_default(), "conferenceData"), (location, "location"), (description, "description")]
        .into_iter()
        .find_map(|(text, source)| {
            meet_from_text(text).map(|m| crate::model::Meet { source: source.to_owned(), ..m })
        })
}

/// ORGANIZER / ATTENDEE: `CN`, `mailto:`, `PARTSTAT`, `ROLE`.
pub(super) fn person(prop: &Prop, me: &str) -> Attendee {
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
