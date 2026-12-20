//! The people and the video call of a Calendar API event: attendees, room, Meet link.

use serde_json::Value;

use crate::ics;
use crate::model::{Attendee, Meet};

use super::convert::{flag, text};

/// The attendees without resources, and the first resource's name (the
/// room). The self attendee is the one flagged `self`, or the calendar.
pub(super) fn people(item: &Value, calendar: &str) -> (Vec<Attendee>, String) {
    let mut room = String::new();
    let mut attendees = Vec::new();
    for person in item["attendees"].as_array().into_iter().flatten() {
        if flag(person, "resource") {
            if room.is_empty() {
                room = text(person, "displayName");
            }
            continue;
        }
        let email = text(person, "email");
        attendees.push(Attendee {
            is_self: flag(person, "self") || email == calendar,
            email,
            display_name: text(person, "displayName"),
            response_status: person["responseStatus"].as_str().unwrap_or("needsAction").to_owned(),
            organizer: flag(person, "organizer"),
            optional: flag(person, "optional"),
            comment: text(person, "comment"),
        });
    }
    (attendees, room)
}

/// conferenceData's video entry point, else `hangoutLink`, else a Meet
/// URL in the location, else in the description.
pub(super) fn meet(item: &Value) -> Option<Meet> {
    let conference = &item["conferenceData"];
    let video = conference["entryPoints"]
        .as_array()
        .and_then(|points| points.iter().find(|p| p["entryPointType"].as_str() == Some("video")))
        .and_then(|p| p["uri"].as_str())
        .or(item["hangoutLink"].as_str());
    if let Some(uri) = video {
        let code = conference["conferenceId"]
            .as_str()
            .map_or_else(|| uri.rsplit('/').next().unwrap_or_default().to_owned(), str::to_owned);
        return Some(Meet { uri: uri.to_owned(), code, source: "conferenceData".into() });
    }
    for key in ["location", "description"] {
        if let Some(mut found) = ics::meet_from_text(item[key].as_str().unwrap_or_default()) {
            found.source = key.to_owned();
            return Some(found);
        }
    }
    None
}
