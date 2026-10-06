//! Calendar API JSON to the protocol's model: calendarList entries to
//! `Calendar`, events to `Event` (times, Meet link, room, my response,
//! read only). Cancelled events give `None`.

use chrono::{Local, NaiveDate, TimeZone};
use serde_json::Value;

use crate::ics;
use crate::model::{Attendee, Calendar, Event, Meet, Organizer, Reminder, Reminders};

/// Where an event comes from.
pub struct Source<'a> {
    pub account: &'a str,
    pub calendar: &'a str,
    pub access_role: &'a str,
}

fn text(value: &Value, key: &str) -> String {
    value[key].as_str().unwrap_or_default().to_owned()
}

fn flag(value: &Value, key: &str) -> bool {
    value[key].as_bool().unwrap_or(false)
}

pub fn calendar(item: &Value, account: &str) -> Calendar {
    let name = item["summaryOverride"]
        .as_str()
        .filter(|s| !s.is_empty())
        .map_or_else(|| text(item, "summary"), str::to_owned);
    Calendar {
        id: text(item, "id"),
        account: account.to_owned(),
        name,
        color: text(item, "backgroundColor"),
        access_role: text(item, "accessRole"),
        primary: flag(item, "primary"),
        selected: flag(item, "selected"),
        default_reminders: reminder_list(&item["defaultReminders"]),
    }
}

fn reminder_list(value: &Value) -> Vec<Reminder> {
    value
        .as_array()
        .map(|list| {
            list.iter()
                .map(|r| Reminder { method: text(r, "method"), minutes: r["minutes"].as_i64().unwrap_or(0) })
                .collect()
        })
        .unwrap_or_default()
}

/// `(ms, all_day)` of an event's `start` or `end`: `dateTime` (RFC 3339),
/// or `date` at local midnight.
pub fn time(value: &Value) -> Option<(i64, bool)> {
    if let Some(date_time) = value["dateTime"].as_str() {
        return chrono::DateTime::parse_from_rfc3339(date_time).ok().map(|t| (t.timestamp_millis(), false));
    }
    let date = NaiveDate::parse_from_str(value["date"].as_str()?, "%Y-%m-%d").ok()?;
    let midnight = Local.from_local_datetime(&date.and_hms_opt(0, 0, 0)?).earliest()?;
    Some((midnight.timestamp_millis(), true))
}

/// An event; `recurrence` (the series' rules) is filled in by the caller.
pub fn event(item: &Value, from: &Source) -> Option<Event> {
    if item["status"].as_str() == Some("cancelled") {
        return None;
    }
    let (start, all_day) = time(&item["start"])?;
    let (end, _) = time(&item["end"])?;
    let organizer = Organizer {
        email: text(&item["organizer"], "email"),
        display_name: text(&item["organizer"], "displayName"),
        is_self: flag(&item["organizer"], "self"),
    };
    let (attendees, room) = people(item, from.calendar);
    let mine = organizer.is_self || organizer.email == from.calendar;
    let my_response = attendees
        .iter()
        .find(|a| a.is_self)
        .map_or_else(|| "accepted".to_owned(), |a| a.response_status.clone());
    let read_only = matches!(from.access_role, "reader" | "freeBusyReader")
        || (!mine && !flag(item, "guestsCanModify"))
        || flag(item, "locked")
        || flag(item, "privateCopy");
    Some(Event {
        id: text(item, "id"),
        recurring_event_id: item["recurringEventId"].as_str().map(str::to_owned),
        ical_uid: text(item, "iCalUID"),
        calendar: from.calendar.to_owned(),
        account: from.account.to_owned(),
        title: text(item, "summary"),
        start,
        end,
        all_day,
        status: item["status"].as_str().unwrap_or("confirmed").to_owned(),
        transparency: item["transparency"].as_str().unwrap_or("opaque").to_owned(),
        event_type: item["eventType"].as_str().unwrap_or("default").to_owned(),
        location: text(item, "location"),
        room,
        description: text(item, "description"),
        html_link: text(item, "htmlLink"),
        meet: meet(item),
        organizer,
        attendees,
        my_response,
        reminders: Reminders {
            use_default: item["reminders"]["useDefault"].as_bool().unwrap_or(true),
            overrides: reminder_list(&item["reminders"]["overrides"]),
        },
        recurrence: strings(&item["recurrence"]),
        recurrence_text: String::new(),
        read_only,
    })
}

/// The attendees without resources, and the first resource's name (the
/// room). The self attendee is the one flagged `self`, or the calendar.
fn people(item: &Value, calendar: &str) -> (Vec<Attendee>, String) {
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
fn meet(item: &Value) -> Option<Meet> {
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

/// The readable text of the event's series rules ("" when it does not
/// repeat); its local start day fills what a bare rule leaves implicit.
pub fn describe(event: &mut Event) {
    event.recurrence_text = if event.recurrence.is_empty() {
        String::new()
    } else {
        let day = Local.timestamp_millis_opt(event.start).single().map(|t| t.date_naive());
        ics::describe(&event.recurrence, day)
    };
}

pub fn strings(value: &Value) -> Vec<String> {
    value
        .as_array()
        .map(|list| list.iter().filter_map(Value::as_str).map(str::to_owned).collect())
        .unwrap_or_default()
}
