//! Fake mode (PROTOCOL.md, "Fake mode"): answers every request from a
//! fixture, with no D-Bus and no network.

mod controls;
mod edit;
mod fixture;
mod ics;
mod moving;
mod reads;
mod series;
mod state;
mod writes;

#[cfg(test)]
mod tests;

use std::sync::{LazyLock, Mutex};
use std::time::Duration;

use crate::proto::{self, Handled, Req};
use reads::Reply;
use state::State;

type Handler = fn(&mut State, &Req) -> Reply;

const HANDLERS: &[(&str, Handler)] = &[
    ("accounts", reads::accounts),
    ("openPanel", reads::open_panel),
    ("setAccounts", reads::set_accounts),
    ("calendars", reads::calendars),
    ("window", reads::window),
    ("refresh", reads::refresh),
    ("poll", reads::poll),
    ("search", reads::search),
    ("rsvp", writes::rsvp),
    ("create", writes::create),
    ("update", writes::update),
    ("move", writes::move_event),
    ("remove", writes::remove),
    ("restore", writes::restore),
    ("ics", ics::ics),
    ("icsClear", ics::ics_clear),
    ("fakeState", controls::fake_state),
    ("fakeOffline", controls::fake_offline),
    ("fakeGoa", controls::fake_goa),
    ("fakeInvite", controls::fake_invite),
    ("fakeDelay", controls::fake_delay),
];

static STATE: LazyLock<Mutex<State>> = LazyLock::new(|| Mutex::new(load()));

pub fn enabled() -> bool {
    std::env::var("ISLA_CALENDAR_FAKE").is_ok_and(|v| v == "1")
}

/// Loads the fixture now, so the first request does not wait for it.
pub fn start() {
    LazyLock::force(&STATE);
}

/// The fixture (`ISLA_CALENDAR_FIXTURE`, else the source tree's) placed at
/// its base day; an empty world when it cannot be read.
fn load() -> State {
    let path = std::env::var("ISLA_CALENDAR_FIXTURE")
        .unwrap_or_else(|_| concat!(env!("CARGO_MANIFEST_DIR"), "/fixtures/mock.json").to_owned());
    match fixture::load(&path, fixture::base_day()) {
        Ok(fixture) => State::new(fixture),
        Err(error) => {
            eprintln!("isla-calendar (fake): {error:#}");
            State::default()
        }
    }
}

/// Takes every request: unknown commands fail with `invalid`.
pub fn handle(req: Req) -> Handled {
    let Some((_, handler)) = HANDLERS.iter().find(|(cmd, _)| *cmd == req.cmd) else {
        let cmd = req.cmd.clone();
        req.fail("invalid", format!("unknown command `{cmd}`"));
        return Ok(());
    };
    let state = &*STATE;
    let (reply, delay) = {
        let mut s = state.lock().unwrap_or_else(|poisoned| poisoned.into_inner());
        (handler(&mut s, &req), s.delay_ms)
    };
    if delay == 0 {
        deliver(req, reply);
    } else {
        std::thread::spawn(move || {
            std::thread::sleep(Duration::from_millis(delay));
            deliver(req, reply);
        });
    }
    Ok(())
}

/// The reply, then its events.
fn deliver(req: Req, reply: Reply) {
    match reply {
        Ok((result, emits)) => {
            req.ok(result);
            for (name, fields) in emits {
                proto::event(name, fields);
            }
        }
        Err(error) => req.finish(Err(error)),
    }
}
