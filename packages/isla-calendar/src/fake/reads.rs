//! Fake answers to the reading and syncing requests: accounts, openPanel,
//! setAccounts, calendars, window, refresh, poll and search.

use anyhow::Result;
use serde_json::{Value, json};

use super::state::{Emits, State};
use crate::model::Event;
use crate::proto::{self, Failure, Req};

pub type Reply = Result<(Value, Emits)>;

pub fn accounts(s: &mut State, _req: &Req) -> Reply {
    Ok((json!({ "accounts": s.goa_accounts() }), vec![]))
}

pub fn open_panel(_s: &mut State, req: &Req) -> Reply {
    let account = req.get("account").and_then(Value::as_str).unwrap_or("");
    eprintln!("isla-calendar (fake): would open gnome-control-center online-accounts {account}");
    Ok((json!({}), vec![]))
}

pub fn set_accounts(s: &mut State, req: &Req) -> Reply {
    let on: Vec<String> = req
        .get("on")
        .and_then(Value::as_array)
        .ok_or_else(|| Failure::new("invalid", "missing array `on`"))?
        .iter()
        .filter_map(|v| v.as_str().map(str::to_owned))
        .collect();
    s.announced.retain(|id| on.contains(id));
    // Like the real helper: an account turned on reads its disk cache, and
    // when it synced before sends it, whatever its state; then the states
    // known now; all before the reply. Syncs follow it.
    let added: Vec<String> = on.iter().filter(|id| !s.on.contains(id)).cloned().collect();
    s.on = on.clone();
    for id in &added {
        let synced = s.disk.get(id).copied().unwrap_or(0);
        if let Some(a) = s.accounts.iter_mut().find(|a| a.id == *id).filter(|_| synced > 0) {
            a.synced_at = a.synced_at.max(synced);
            let (name, fields) = s.snapshot(id);
            proto::event(name, fields);
        }
    }
    let (name, fields) = s.accounts_changed();
    proto::event(name, fields);
    let emits = on.iter().flat_map(|id| s.sync(id)).collect();
    Ok((json!({}), emits))
}

pub fn calendars(s: &mut State, req: &Req) -> Reply {
    let account = req.str("account")?;
    if s.account(&account).is_none() {
        return Err(Failure::new("notFound", format!("account {account}")).into());
    }
    Ok((json!({ "calendars": s.calendars_of(&account) }), vec![]))
}

pub fn window(s: &mut State, req: &Req) -> Reply {
    let (from, to) = (req.i64("from")?, req.i64("to")?);
    let widened = from < s.window.0 || to > s.window.1;
    s.window = (s.window.0.min(from), s.window.1.max(to));
    let on: Vec<String> = s.on.iter().filter(|id| s.is_on(id)).cloned().collect();
    let mut events: Vec<Event> = on.iter().flat_map(|id| s.shown(id, from, to)).collect();
    sort(&mut events);
    let emits = if widened { on.iter().map(|id| s.snapshot(id)).collect() } else { vec![] };
    Ok((json!({ "events": events }), emits))
}

pub fn refresh(s: &mut State, _req: &Req) -> Reply {
    let on = s.on.clone();
    Ok((json!({}), on.iter().flat_map(|id| s.sync(id)).collect()))
}

pub fn poll(_s: &mut State, req: &Req) -> Reply {
    let seconds = req.i64("seconds").unwrap_or(300);
    eprintln!("isla-calendar (fake): poll every {seconds} s");
    Ok((json!({}), vec![]))
}

/// Case and accent folded substring over title, location, description and
/// attendee names, over the on accounts in `[from, to)` (default: the window).
pub fn search(s: &mut State, req: &Req) -> Reply {
    let query = fold(&req.str("q")?);
    let from = req.i64("from").unwrap_or(i64::MIN);
    let to = req.i64("to").unwrap_or(i64::MAX);
    let mut events: Vec<Event> =
        s.on.iter()
            .flat_map(|id| s.shown(id, from, to))
            .filter(|e| !query.is_empty() && matches(e, &query))
            .collect();
    sort(&mut events);
    Ok((json!({ "events": events }), vec![]))
}

pub fn matches(e: &Event, folded_query: &str) -> bool {
    let names =
        e.attendees.iter().map(|a| a.display_name.as_str()).chain([e.organizer.display_name.as_str()]);
    [e.title.as_str(), &e.location, &e.description]
        .into_iter()
        .chain(names)
        .any(|f| fold(f).contains(folded_query))
}

/// Lower case without accents ("Ação" -> "acao").
pub fn fold(text: &str) -> String {
    text.to_lowercase()
        .chars()
        .map(|c| match c {
            'á' | 'à' | 'â' | 'ã' | 'ä' => 'a',
            'é' | 'è' | 'ê' | 'ë' => 'e',
            'í' | 'ì' | 'î' | 'ï' => 'i',
            'ó' | 'ò' | 'ô' | 'õ' | 'ö' => 'o',
            'ú' | 'ù' | 'û' | 'ü' => 'u',
            'ç' => 'c',
            'ñ' => 'n',
            other => other,
        })
        .collect()
}

pub fn sort(events: &mut [Event]) {
    events.sort_by(|a, b| (a.start, !a.all_day, &a.id).cmp(&(b.start, !b.all_day, &b.id)));
}
