//! The checks a fake write passes like the API would: the calendar is writable, the event exists.

use std::collections::HashMap;

use anyhow::Result;

use crate::fake::state::State;
use crate::model::Event;
use crate::proto::Failure;

impl State {
    /// Checks a write to `calendar` of `account` like the API answers it.
    pub fn writable(&self, account: &str, calendar: &str) -> Result<()> {
        if self.offline {
            return Err(Failure::new("offline", "fake mode is offline").into());
        }
        let Some(acc) = self.account(account).filter(|_| self.is_on(account)) else {
            return Err(Failure::new("notFound", format!("account {account} is not on")).into());
        };
        match acc.state.as_str() {
            "ok" => {}
            "reauth" => return Err(Failure::new("reauth", "GOA needs a new sign in").into()),
            "blocked" => return Err(Failure::new("blocked", "admin_policy_enforced").into()),
            "ics" => return Err(Failure::new("readOnly", "the account is read from its iCal address").into()),
            other => return Err(Failure::new("goa", format!("account state {other}")).into()),
        }
        let cal = self.calendars.iter().find(|c| c.id == calendar && c.account == account);
        match cal.map(|c| c.access_role.as_str()) {
            Some("owner" | "writer") => Ok(()),
            Some(_) => Err(Failure::new("readOnly", format!("calendar {calendar} is read only")).into()),
            None => Err(Failure::new("notFound", format!("calendar {calendar}")).into()),
        }
    }

    /// The event `id` of `account`, or `notFound`.
    pub fn event(&self, account: &str, id: &str) -> Result<&Event> {
        self.events
            .iter()
            .find(|e| e.id == id && e.account == account)
            .ok_or_else(|| Failure::new("notFound", format!("event {id}")).into())
    }

    /// Display names by email, from every attendee seen (for new guests).
    pub fn names(&self) -> HashMap<String, String> {
        self.events
            .iter()
            .flat_map(|e| &e.attendees)
            .filter(|a| !a.display_name.is_empty())
            .map(|a| (a.email.to_ascii_lowercase(), a.display_name.clone()))
            .collect()
    }
}
