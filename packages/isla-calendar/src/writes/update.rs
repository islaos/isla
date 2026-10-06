//! `update` per scope: `instance` patches the event, `all` patches the
//! series' master (times shifted by the instance's move), `following`
//! ends the series before the instance and inserts a new one from it.

use anyhow::Result;
use serde_json::{Value, json};

use super::{answer, apply_meet, draft, noted, portable, target};
use crate::google::body::{draft_body, local_zone, write_query};
use crate::google::calls::{get_event, insert_event, instances_before, patch_event, send_updates};
use crate::google::convert::{strings, time};
use crate::google::rrule::{continue_after, end_before, has_count};
use crate::model::Draft;
use crate::proto::{Failure, Req};
use crate::sync::api;

/// What every scope needs.
struct Edit<'a> {
    req: &'a Req,
    account: String,
    calendar: String,
    draft: Draft,
    notify: bool,
    /// The event as Google has it now.
    current: Value,
}

pub fn update(req: &Req) -> Result<Value> {
    let (account, calendar, _) = target(req)?;
    let event = req.str("event")?;
    let scope = req.get("scope").and_then(Value::as_str).unwrap_or("instance").to_owned();
    let current = noted(&account, get_event(api(), &account, &calendar, &event))?;
    let edit = Edit { req, draft: draft(req)?, notify: req.bool("notify", true), current, account, calendar };
    let series = edit.current["recurringEventId"].as_str().map(str::to_owned);
    let saved = match (scope.as_str(), series) {
        ("all", Some(master)) => all(&edit, &master),
        ("following", Some(master)) => following(&edit, &master),
        _ => instance(&edit, &event),
    };
    answer(&edit.account, &edit.calendar, &noted(&edit.account, saved)?)
}

fn instance(edit: &Edit, event: &str) -> Result<Value, Failure> {
    let mut draft = edit.draft.clone();
    if edit.current["recurringEventId"].is_string() {
        // One instance has no rules of its own.
        draft.recurrence = None;
    }
    let mut body = draft_body(&draft, Some(&edit.current), &local_zone())?;
    apply_meet(edit.req, &mut body, &edit.current);
    patch_event(api(), &edit.account, &edit.calendar, event, &body, &write_query(edit.notify))
}

fn all(edit: &Edit, master_id: &str) -> Result<Value, Failure> {
    let master = get_event(api(), &edit.account, &edit.calendar, master_id)?;
    let draft = shift(&edit.draft, &edit.current, &master);
    let mut body = draft_body(&draft, Some(&master), &local_zone())?;
    apply_meet(edit.req, &mut body, &master);
    patch_event(api(), &edit.account, &edit.calendar, master_id, &body, &write_query(edit.notify))
}

/// The draft's times moved onto the master: the instance's shift applied
/// to the series' start, the draft's duration kept.
pub fn shift(draft: &Draft, instance: &Value, master: &Value) -> Draft {
    let mut out = draft.clone();
    let (Some((was, _)), Some((series_start, _))) = (time(&instance["start"]), time(&master["start"])) else {
        return out;
    };
    if let Some(start) = draft.start {
        out.start = Some(series_start + (start - was));
    }
    if let Some(end) = draft.end {
        out.end = Some(out.start.unwrap_or(series_start) + (end - draft.start.unwrap_or(was)));
    }
    out
}

fn following(edit: &Edit, master_id: &str) -> Result<Value, Failure> {
    let api = api();
    let (account, calendar) = (edit.account.as_str(), edit.calendar.as_str());
    let master = get_event(api, account, calendar, master_id)?;
    let cut = time(&edit.current["originalStartTime"]).or_else(|| time(&edit.current["start"]));
    let (Some((cut, all_day)), Some((series_start, _))) = (cut, time(&master["start"])) else {
        return Err(Failure::new("invalid", "the instance has no start"));
    };
    if cut <= series_start {
        // From the first instance on is the whole series.
        return all(edit, master_id);
    }
    let rules = strings(&master["recurrence"]);
    let consumed =
        if has_count(&rules) { instances_before(api, account, calendar, master_id, cut)? } else { 0 };
    let ended = json!({ "recurrence": end_before(&rules, cut, all_day) });
    patch_event(api, account, calendar, master_id, &ended, &[("sendUpdates", send_updates(edit.notify))])?;
    let body = new_series(edit, &master, continue_after(&rules, consumed))?;
    insert_event(api, account, calendar, &body, &write_query(edit.notify))
}

/// The series that goes on from the instance: the master's fields, the
/// instance's times, the draft's changes.
fn new_series(edit: &Edit, master: &Value, rules: Vec<String>) -> Result<Value, Failure> {
    let zone = local_zone();
    let mut base = portable(master);
    base["start"] = edit.current["start"].clone();
    base["end"] = edit.current["end"].clone();
    base["recurrence"] = json!(rules);
    let changes = draft_body(&edit.draft, Some(&base), &zone)?;
    if let (Some(base), Some(changes)) = (base.as_object_mut(), changes.as_object()) {
        base.extend(changes.clone());
    }
    for key in ["start", "end"] {
        // Google needs the zone of a recurring event's times.
        if base[key]["dateTime"].is_string() && base[key]["timeZone"].is_null() {
            let master_zone = master[key]["timeZone"].as_str().unwrap_or(&zone).to_owned();
            base[key]["timeZone"] = json!(master_zone);
        }
    }
    apply_meet(edit.req, &mut base, master);
    if base["conferenceData"].is_null()
        && let Some(object) = base.as_object_mut()
    {
        object.remove("conferenceData");
    }
    Ok(base)
}
