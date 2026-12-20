//! The user's display session: which logind session the actions and polkit's
//! agent work on.

use std::os::unix::fs::MetadataExt;

use zbus::blocking::Connection;
use zbus::blocking::proxy::Proxy;
use zbus::zvariant::OwnedObjectPath;

use super::{Fault, MANAGER, MANAGER_PATH, SESSION, USER, proxy};

/// One of the user's sessions as logind describes it.
struct Seen {
    id: String,
    seat: String,
    kind: String,
    active: bool,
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
pub(super) fn display_session(conn: &Connection, manager: &Proxy<'_>) -> Result<String, Fault> {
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
}
