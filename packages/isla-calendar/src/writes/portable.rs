//! Event bodies carried over: the Meet link a request adds or drops, the parts worth copying.

use serde_json::Value;

use crate::google::body::meet_request;
use crate::proto::Req;

/// Adds or removes the Meet link per the request's optional `meet`.
pub(super) fn apply_meet(req: &Req, body: &mut Value, current: &Value) {
    let has = !current["conferenceData"].is_null() || current["hangoutLink"].is_string();
    match req.get("meet").and_then(Value::as_bool) {
        Some(true) if !has => body["conferenceData"] = meet_request(),
        Some(false) if has => body["conferenceData"] = Value::Null,
        _ => {}
    }
}

/// The parts of an event worth copying into a new one (`events.import`
/// or a split series' insert): no ids, no server fields.
pub(super) fn portable(event: &Value) -> Value {
    const KEYS: &[&str] = &[
        "summary",
        "description",
        "location",
        "start",
        "end",
        "recurrence",
        "attendees",
        "reminders",
        "transparency",
        "visibility",
        "colorId",
        "conferenceData",
        "guestsCanModify",
        "guestsCanInviteOthers",
        "guestsCanSeeOtherGuests",
        "extendedProperties",
    ];
    let mut copy = serde_json::Map::new();
    for key in KEYS {
        if let Some(value) = event.get(*key).filter(|v| !v.is_null()) {
            copy.insert((*key).to_owned(), value.clone());
        }
    }
    if let Some(conference) = copy.get_mut("conferenceData").and_then(Value::as_object_mut) {
        conference.remove("createRequest");
    }
    Value::Object(copy)
}
