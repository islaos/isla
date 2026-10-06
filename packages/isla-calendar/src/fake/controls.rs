//! The fake-only requests that stage scenes: fakeState, fakeOffline,
//! fakeGoa, fakeInvite and fakeDelay (PROTOCOL.md, "Fake mode").

use serde_json::{Value, json};

use super::reads::Reply;
use super::state::State;
use crate::proto::{Failure, Req};

const STATES: [&str; 5] = ["ok", "reauth", "blocked", "ics", "calendarOff"];

pub fn fake_state(s: &mut State, req: &Req) -> Reply {
    let (account, state) = (req.str("account")?, req.str("state")?);
    if !STATES.contains(&state.as_str()) {
        return Err(Failure::new("invalid", format!("state {state}")).into());
    }
    let a = s
        .accounts
        .iter_mut()
        .find(|a| a.id == account)
        .ok_or_else(|| Failure::new("notFound", account.clone()))?;
    a.attention = state == "reauth";
    a.calendar_enabled = state != "calendarOff";
    a.ics = state == "ics";
    a.reason = if state == "blocked" { "admin_policy_enforced".into() } else { String::new() };
    a.state = state;
    let mut emits = vec![s.accounts_changed()];
    emits.extend(s.sync(&account));
    Ok((json!({}), emits))
}

pub fn fake_offline(s: &mut State, req: &Req) -> Reply {
    s.offline = req.bool("on", true);
    if s.offline {
        let last = s.accounts.iter().map(|a| a.synced_at).max().filter(|t| *t > 0);
        let since = req.i64("since").ok().or(last).unwrap_or_else(|| chrono::Utc::now().timestamp_millis());
        return Ok((json!({}), vec![("offline", json!({ "since": since }))]));
    }
    let on = s.on.clone();
    let mut emits = vec![("online", json!({}))];
    emits.extend(on.iter().flat_map(|id| s.sync(id)));
    Ok((json!({}), emits))
}

pub fn fake_goa(s: &mut State, req: &Req) -> Reply {
    let ids = req
        .get("accounts")
        .and_then(Value::as_array)
        .ok_or_else(|| Failure::new("invalid", "missing `accounts`"))?;
    let ids: Vec<String> = ids.iter().filter_map(|v| v.as_str().map(str::to_owned)).collect();
    s.goa = s.accounts.iter().map(|a| a.id.clone()).filter(|id| ids.contains(id)).collect();
    Ok((json!({}), vec![s.accounts_changed()]))
}

pub fn fake_invite(s: &mut State, _req: &Req) -> Reply {
    let invite = s.invite.clone().ok_or_else(|| Failure::new("notFound", "the fixture has no invite"))?;
    if !s.events.iter().any(|e| e.id == invite.id) {
        s.events.push(invite.clone());
    }
    let account = invite.account.clone();
    if !s.is_on(&account) {
        return Ok((json!({}), vec![]));
    }
    Ok((json!({}), vec![("invite", json!({ "invite": invite })), s.snapshot(&account)]))
}

pub fn fake_delay(s: &mut State, req: &Req) -> Reply {
    s.delay_ms = req.i64("ms")?.max(0) as u64;
    Ok((json!({}), vec![]))
}
