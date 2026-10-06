//! The data the helper reports (PROTOCOL.md, "Data"): accounts, calendars
//! and events, serialized with the protocol's camelCase field names.

use serde::{Deserialize, Serialize};

/// One GOA Google account, connected in Isla or not.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Account {
    pub id: String,
    pub email: String,
    /// "google" (gmail.com, googlemail.com) or "workspace".
    pub kind: String,
    pub calendar_enabled: bool,
    pub attention: bool,
    /// ok | reauth | blocked | ics | calendarOff | apiDisabled | error
    pub state: String,
    #[serde(default)]
    pub reason: String,
    #[serde(default)]
    pub synced_at: i64,
    #[serde(default)]
    pub ics: bool,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Reminder {
    pub method: String,
    pub minutes: i64,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Calendar {
    pub id: String,
    pub account: String,
    /// summaryOverride || summary
    pub name: String,
    /// calendarList backgroundColor ("#4986e7").
    pub color: String,
    /// owner | writer | reader | freeBusyReader
    pub access_role: String,
    pub primary: bool,
    pub selected: bool,
    #[serde(default)]
    pub default_reminders: Vec<Reminder>,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Meet {
    pub uri: String,
    pub code: String,
    /// conferenceData | location | description
    pub source: String,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Attendee {
    pub email: String,
    #[serde(default)]
    pub display_name: String,
    /// needsAction | declined | tentative | accepted
    pub response_status: String,
    #[serde(default)]
    pub organizer: bool,
    #[serde(default, rename = "self")]
    pub is_self: bool,
    #[serde(default)]
    pub optional: bool,
    /// The guest's note with their answer (`""` when none).
    #[serde(default, skip_serializing_if = "String::is_empty")]
    pub comment: String,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Reminders {
    pub use_default: bool,
    #[serde(default)]
    pub overrides: Vec<Reminder>,
}

/// The organizer; `self` is a keyword, so the field is renamed.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Organizer {
    pub email: String,
    #[serde(default)]
    pub display_name: String,
    #[serde(default, rename = "self")]
    pub is_self: bool,
}

/// One event instance (recurring events are expanded, `singleEvents`).
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Event {
    pub id: String,
    #[serde(default)]
    pub recurring_event_id: Option<String>,
    #[serde(default, rename = "iCalUID")]
    pub ical_uid: String,
    pub calendar: String,
    pub account: String,
    pub title: String,
    /// Unix ms; all-day events at local midnight, end exclusive.
    pub start: i64,
    pub end: i64,
    pub all_day: bool,
    pub status: String,
    pub transparency: String,
    pub event_type: String,
    #[serde(default)]
    pub location: String,
    #[serde(default)]
    pub room: String,
    #[serde(default)]
    pub description: String,
    #[serde(default)]
    pub html_link: String,
    #[serde(default)]
    pub meet: Option<Meet>,
    pub organizer: Organizer,
    #[serde(default)]
    pub attendees: Vec<Attendee>,
    pub my_response: String,
    pub reminders: Reminders,
    #[serde(default)]
    pub recurrence: Vec<String>,
    #[serde(default)]
    pub recurrence_text: String,
    #[serde(default)]
    pub read_only: bool,
}

/// What `create` and `update` send (PROTOCOL.md, "draft"); on update only
/// the fields present change.
#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Draft {
    pub title: Option<String>,
    pub start: Option<i64>,
    pub end: Option<i64>,
    pub all_day: Option<bool>,
    pub location: Option<String>,
    pub description: Option<String>,
    pub attendees: Option<Vec<String>>,
    /// Popup minutes; `Some(None)` = the calendar's default.
    #[serde(default, with = "serde_with_null")]
    pub reminders: Option<Option<Vec<i64>>>,
    pub recurrence: Option<Vec<String>>,
}

/// Tells an absent field (`None`) from an explicit `null` (`Some(None)`).
mod serde_with_null {
    use serde::{Deserialize, Deserializer, Serialize, Serializer};

    pub fn serialize<S: Serializer, T: Serialize>(
        value: &Option<Option<T>>,
        s: S,
    ) -> Result<S::Ok, S::Error> {
        match value {
            Some(inner) => inner.serialize(s),
            None => s.serialize_none(),
        }
    }

    pub fn deserialize<'de, D: Deserializer<'de>, T: Deserialize<'de>>(
        d: D,
    ) -> Result<Option<Option<T>>, D::Error> {
        Option::<T>::deserialize(d).map(Some)
    }
}
