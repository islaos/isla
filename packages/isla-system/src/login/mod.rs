//! logind's session actions on the system bus: suspend, power off, reboot,
//! and logout of the user's display session. PROTOCOL.md, "Session".

use serde_json::json;
use zbus::blocking::Connection;
use zbus::blocking::proxy::{Builder, Proxy};
use zbus::proxy::CacheProperties;

mod session;

use crate::proto::{self, Req};
use session::display_session;
pub(crate) use session::display_session_path;
pub use session::{display_session_id, user_path};

const LOGIND: &str = "org.freedesktop.login1";
const MANAGER_PATH: &str = "/org/freedesktop/login1";
const MANAGER: &str = "org.freedesktop.login1.Manager";
const USER: &str = "org.freedesktop.login1.User";
pub(crate) const SESSION: &str = "org.freedesktop.login1.Session";

#[derive(Clone, Copy)]
enum Action {
    Suspend,
    PowerOff,
    Reboot,
    Logout,
}

impl Action {
    fn parse(name: &str) -> Option<Action> {
        match name {
            "suspend" => Some(Action::Suspend),
            "poweroff" => Some(Action::PowerOff),
            "reboot" => Some(Action::Reboot),
            "logout" => Some(Action::Logout),
            _ => None,
        }
    }
}

pub(crate) enum Fault {
    NotFound,
    Bus(zbus::Error),
}

impl From<zbus::Error> for Fault {
    fn from(error: zbus::Error) -> Fault {
        Fault::Bus(error)
    }
}

impl std::fmt::Display for Fault {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        match self {
            Fault::NotFound => f.write_str("no display session"),
            Fault::Bus(error) => f.write_str(&proto::bus_message(error)),
        }
    }
}

/// Handles `session {action}`; anything else comes back. The call runs on
/// its own thread: polkit may ask, and the stdin loop never waits on it.
pub fn handle(conn: &Connection, req: Req) -> Result<(), Req> {
    if req.cmd != "session" {
        return Err(req);
    }
    let Some(action) = req.str("action").and_then(Action::parse) else {
        req.fail("invalid", "session needs action suspend, poweroff, reboot or logout");
        return Ok(());
    };
    let conn = conn.clone();
    std::thread::spawn(move || match run(&conn, action) {
        Ok(()) => req.ok(json!({})),
        Err(Fault::NotFound) => req.fail("notFound", "no display session"),
        Err(Fault::Bus(error)) => req.fail("failed", &proto::bus_message(&error)),
    });
    Ok(())
}

pub(crate) fn proxy<'a>(conn: &Connection, path: &'a str, iface: &'a str) -> zbus::Result<Proxy<'a>> {
    Builder::new(conn)
        .destination(LOGIND)?
        .path(path)?
        .interface(iface)?
        .cache_properties(CacheProperties::No)
        .build()
}

/// Interactive, so polkit may ask the user.
fn run(conn: &Connection, action: Action) -> Result<(), Fault> {
    let manager = proxy(conn, MANAGER_PATH, MANAGER)?;
    match action {
        Action::Suspend => manager.call::<_, _, ()>("Suspend", &(true,))?,
        Action::PowerOff => manager.call::<_, _, ()>("PowerOff", &(true,))?,
        Action::Reboot => manager.call::<_, _, ()>("Reboot", &(true,))?,
        Action::Logout => {
            let id = display_session(conn, &manager)?;
            manager.call::<_, _, ()>("TerminateSession", &(id,))?;
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::Action;

    #[test]
    fn knows_only_the_four_actions() {
        assert!(Action::parse("suspend").is_some());
        assert!(Action::parse("logout").is_some());
        assert!(Action::parse("hibernate").is_none());
        assert!(Action::parse("PowerOff").is_none());
    }
}
