//! The plain writes: `rsvp` and `create`.

use anyhow::Result;
use serde_json::Value;

use super::{answer, draft, noted, target};
use crate::google::body::{draft_body, local_zone, meet_request, rsvp_body, write_query};
use crate::google::calls::{self, get_event, insert_event, patch_event};
use crate::proto::{Failure, Req};
use crate::sync::api;

pub(super) fn rsvp(req: &Req) -> Result<Value> {
    let (account, calendar, email) = target(req)?;
    let event = req.str("event")?;
    let response = req.str("response")?;
    if !matches!(response.as_str(), "accepted" | "declined" | "tentative" | "needsAction") {
        return Err(Failure::new("invalid", format!("unknown response `{response}`")).into());
    }
    let comment = req.get("comment").and_then(Value::as_str);
    let current = noted(&account, get_event(api(), &account, &calendar, &event))?;
    let patch = rsvp_body(&current, &email, &response, comment);
    let params = [("sendUpdates", calls::send_updates(true))];
    let saved = noted(&account, patch_event(api(), &account, &calendar, &event, &patch, &params))?;
    answer(&account, &calendar, &saved)
}

pub(super) fn create(req: &Req) -> Result<Value> {
    let (account, calendar, _) = target(req)?;
    let mut body = draft_body(&draft(req)?, None, &local_zone())?;
    if req.bool("meet", false) {
        body["conferenceData"] = meet_request();
    }
    let query = write_query(req.bool("notify", true));
    let saved = noted(&account, insert_event(api(), &account, &calendar, &body, &query))?;
    answer(&account, &calendar, &saved)
}
