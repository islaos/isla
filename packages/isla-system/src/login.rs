//! logind's session actions on the system bus: suspend, power off, reboot,
//! and logout of the user's display session. PROTOCOL.md, "Session".

use std::os::unix::fs::MetadataExt;

use serde_json::json;
use zbus::blocking::Connection;
use zbus::blocking::proxy::{Builder, Proxy};
use zbus::proxy::CacheProperties;
use zbus::zvariant::OwnedObjectPath;

use crate::proto::{self, Req};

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

/// One of the user's sessions as logind describes it.
struct Seen {
    id: String,
    seat: String,
    kind: String,
    active: bool,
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

/// The object path of the user's display session (see display_session).
pub(crate) fn display_session_path(conn: &Connection) -> Result<OwnedObjectPath, Fault> {
    let manager = proxy(conn, MANAGER_PATH, MANAGER)?;
    let id = display_session(conn, &manager)?;
    Ok(manager.call("GetSession", &(id,))?)
}

/// The user's display session id (polkit's agent registers for it), or
/// None when logind has none.
pub fn display_session_id(conn: &Connection) -> Option<String> {
    let manager = proxy(conn, MANAGER_PATH, MANAGER).ok()?;
    display_session(conn, &manager).ok()
}

/// The user's logind object path (`GetUser(uid)`), whose `Display` names
/// the display session.
pub fn user_path(conn: &Connection) -> Option<String> {
    let manager = proxy(conn, MANAGER_PATH, MANAGER).ok()?;
    let uid = std::fs::metadata("/proc/self").ok()?.uid();
    manager.call::<_, _, OwnedObjectPath>("GetUser", &(uid,)).ok().map(|p| p.to_string())
}

/// The user's display session: the User's `Display`, else an active
/// graphical session on seat0. The island runs as a user service, outside
/// any session, so GetSessionByPID would find none.
fn display_session(conn: &Connection, manager: &Proxy<'_>) -> Result<String, Fault> {
    let uid = std::fs::metadata("/proc/self").map_err(zbus::Error::from)?.uid();
    let user: OwnedObjectPath = manager.call("GetUser", &(uid,))?;
    let user = proxy(conn, user.as_str(), USER)?;
    let (display, _): (String, OwnedObjectPath) = user.get_property("Display")?;
    if !display.is_empty() {
        return Ok(display);
    }
    let sessions: Vec<(String, OwnedObjectPath)> = user.get_property("Sessions")?;
    let seen: Vec<Seen> =
        sessions.into_iter().filter_map(|(id, path)| describe(conn, id, &path).ok()).collect();
    pick(&seen).ok_or(Fault::NotFound)
}

fn describe(conn: &Connection, id: String, path: &OwnedObjectPath) -> zbus::Result<Seen> {
    let session = proxy(conn, path.as_str(), SESSION)?;
    let (seat, _): (String, OwnedObjectPath) = session.get_property("Seat")?;
    Ok(Seen { id, seat, kind: session.get_property("Type")?, active: session.get_property("Active")? })
}

/// The first active Wayland or X11 session on seat0.
fn pick(sessions: &[Seen]) -> Option<String> {
    sessions
        .iter()
        .find(|s| s.active && s.seat == "seat0" && matches!(s.kind.as_str(), "wayland" | "x11"))
        .map(|s| s.id.clone())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn seen(id: &str, seat: &str, kind: &str, active: bool) -> Seen {
        Seen { id: id.into(), seat: seat.into(), kind: kind.into(), active }
    }

    #[test]
    fn picks_the_active_graphical_session_on_seat0() {
        let sessions = [
            seen("1", "", "tty", true),
            seen("2", "seat0", "wayland", false),
            seen("3", "seat1", "x11", true),
            seen("4", "seat0", "tty", true),
            seen("5", "seat0", "x11", true),
            seen("6", "seat0", "wayland", true),
        ];
        assert_eq!(pick(&sessions).as_deref(), Some("5"));
    }

    #[test]
    fn finds_nothing_without_a_graphical_session() {
        assert_eq!(pick(&[seen("1", "seat0", "tty", true), seen("2", "", "unspecified", true)]), None);
        assert_eq!(pick(&[]), None);
    }

    #[test]
    fn knows_only_the_four_actions() {
        assert!(Action::parse("suspend").is_some());
        assert!(Action::parse("logout").is_some());
        assert!(Action::parse("hibernate").is_none());
        assert!(Action::parse("PowerOff").is_none());
    }
}
