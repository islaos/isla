//! Fake answers to the ICS fallback (ics, icsClear): an account read from a secret address.

use serde_json::json;

use super::reads::Reply;
use super::state::State;
use crate::ics::valid_url;
use crate::proto::{Failure, Req};

pub fn ics(s: &mut State, req: &Req) -> Reply {
    let (account, url) = (req.str("account")?, req.str("url")?);
    if !valid_url(&url) {
        return Err(Failure::new("invalid", "not a secret iCal address").into());
    }
    if s.offline {
        return Err(Failure::new("offline", "fake mode is offline").into());
    }
    set_ics(s, &account, true)?;
    let count = s.events.iter().filter(|e| e.account == account).count();
    let mut emits = vec![s.accounts_changed()];
    emits.extend(s.sync(&account));
    Ok((json!({ "count": count }), emits))
}

pub fn ics_clear(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    set_ics(s, &account, false)?;
    let mut emits = vec![s.accounts_changed()];
    emits.extend(s.sync(&account));
    Ok((json!({}), emits))
}

fn set_ics(s: &mut State, account: &str, on: bool) -> anyhow::Result<()> {
    s.account(account).ok_or_else(|| Failure::new("notFound", format!("account {account}")))?;
    let a = s.accounts.iter_mut().find(|a| a.id == account).expect("checked above");
    a.ics = on;
    match (on, a.state.as_str()) {
        (true, _) => a.state = "ics".into(),
        (false, "ics") => a.state = "ok".into(),
        _ => {}
    }
    Ok(())
}
