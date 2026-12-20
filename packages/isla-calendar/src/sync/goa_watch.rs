//! Following GOA: re-reading its accounts, probing the ones no sync has
//! judged, and syncing again what a GOA change touched.

use super::status::emit_accounts;
use super::{api, engine, worker};
use crate::model::Account;
use crate::proto::Failure;
use crate::{feed, goa};

/// Re-reads GOA's accounts (and the ICS addresses of new ones); gives
/// back the previous list. An account signed in again (AttentionNeeded
/// cleared) loses its old verdict.
pub fn read_goa() -> Result<Vec<Account>, Failure> {
    let list = goa::accounts()?;
    {
        let mut engine = engine();
        let was_flagged = |id: &str| engine.goa.iter().any(|a| a.id == id && a.attention);
        let fixed: Vec<String> =
            list.iter().filter(|a| !a.attention && was_flagged(&a.id)).map(|a| a.id.clone()).collect();
        for id in fixed {
            engine.states.remove(&id);
        }
    }
    feed::discover(&list);
    probe(&list);
    Ok(std::mem::replace(&mut engine().goa, list))
}

/// Asks GOA for a token of the accounts no sync has judged yet: one it
/// cannot give means a new sign in, even before GOA sets AttentionNeeded
/// (it only does after a try).
fn probe(accounts: &[Account]) {
    for account in accounts {
        let unknown = {
            let engine = engine();
            !engine.states.contains_key(&account.id) && !engine.feeds.contains_key(&account.id)
        };
        if !unknown || !account.calendar_enabled {
            continue;
        }
        if let Err(failure) = api().token(&account.id)
            && failure.code == "reauth"
        {
            engine().states.insert(account.id.clone(), ("reauth".into(), failure.message));
        }
    }
}

/// GOA signalled a change: report it, and sync again the accounts that
/// are on and new to GOA, had Calendar switched, or got signed in again
/// (AttentionNeeded cleared).
pub fn goa_changed() {
    let old = match read_goa() {
        Ok(old) => old,
        Err(failure) => {
            eprintln!("isla-calendar: {failure}");
            Vec::new()
        }
    };
    emit_accounts();
    let retry: Vec<String> = {
        let engine = engine();
        // Unchanged: same Calendar switch, and not a cleared AttentionNeeded.
        let moved = |now: &Account| {
            !old.iter().any(|a| {
                a.id == now.id
                    && a.calendar_enabled == now.calendar_enabled
                    && (now.attention || !a.attention)
            })
        };
        engine.goa.iter().filter(|a| engine.on.contains(&a.id) && moved(a)).map(|a| a.id.clone()).collect()
    };
    if !retry.is_empty() {
        worker::queue(retry, true);
    }
}
