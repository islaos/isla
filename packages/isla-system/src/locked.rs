//! The display session's lock as logind keeps it: its `LockedHint`, which
//! the lock screen (isla-lock) sets once the compositor confirmed every
//! screen covered, becomes the `locked` event, once at start and on every
//! change. The island waits on it before a suspend, and keeps notifications
//! for later while it holds. PROTOCOL.md, "Lock".

use serde_json::json;
use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, MessageIterator};
use zbus::fdo::PropertiesChanged;
use zbus::message::Type;

use crate::login::{self, SESSION};
use crate::proto;
use crate::sleep::from_logind;

const HINT: &str = "LockedHint";

/// Follows the display session's LockedHint for the life of the process, on
/// its own thread. Blocks on PropertiesChanged; polls nothing.
pub fn start(conn: &Connection) {
    let conn = conn.clone();
    std::thread::spawn(move || {
        if let Err(error) = watch(&conn) {
            eprintln!("isla-system: watching the session's lock: {error}");
        }
    });
}

/// The hint as reported last, so a change that leaves it alone (another
/// property of the session) sends nothing.
struct Reported(Option<bool>);

impl Reported {
    fn report(&mut self, locked: bool) {
        if self.0 != Some(locked) {
            self.0 = Some(locked);
            proto::event("locked", json!({ "locked": locked }));
        }
    }
}

fn watch(conn: &Connection) -> Result<(), String> {
    let path = login::display_session_path(conn).map_err(|fault| fault.to_string())?;
    let bus = |error: zbus::Error| proto::bus_message(&error);
    let dbus = DBusProxy::new(conn).map_err(bus)?;
    let rule = MatchRule::builder()
        .msg_type(Type::Signal)
        .interface("org.freedesktop.DBus.Properties")
        .and_then(|b| b.member("PropertiesChanged"))
        .and_then(|b| b.path(path.as_str()))
        .map_err(bus)?
        .build();
    // Subscribed before the first read, so a change in between still comes.
    let messages = MessageIterator::for_match_rule(rule, conn, None).map_err(bus)?;
    let session = login::proxy(conn, path.as_str(), SESSION).map_err(bus)?;
    let mut reported = Reported(None);
    reported.report(session.get_property(HINT).map_err(bus)?);
    for message in messages {
        let Ok(message) = message else { continue };
        if !from_logind(&dbus, &message) {
            continue;
        }
        let Some(signal) = PropertiesChanged::from_message(message) else { continue };
        let Ok(args) = signal.args() else { continue };
        if args.interface_name().as_str() != SESSION {
            continue;
        }
        if let Some(value) = args.changed_properties().get(HINT) {
            if let Ok(locked) = value.downcast_ref::<bool>() {
                reported.report(locked);
            }
        } else if args.invalidated_properties().contains(&HINT)
            && let Ok(locked) = session.get_property(HINT)
        {
            reported.report(locked);
        }
    }
    Ok(())
}
