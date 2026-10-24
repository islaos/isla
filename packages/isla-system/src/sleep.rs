//! logind's sleep on the system bus: `PrepareForSleep(false)`, the machine
//! woke up, becomes the `resumed` event, so services that wait on wall
//! clock deadlines (Keep awake, night light) check them at once. The
//! island's timers run on the monotonic clock, which stops while asleep.
//! PROTOCOL.md, "Resume".

use serde_json::json;
use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, MessageIterator};
use zbus::message::{Message, Type};
use zbus::names::{BusName, WellKnownName};

use crate::proto;

const LOGIND: &str = "org.freedesktop.login1";
const MANAGER_PATH: &str = "/org/freedesktop/login1";
const MANAGER: &str = "org.freedesktop.login1.Manager";

/// Follows logind's PrepareForSleep for the life of the process, on its
/// own thread. Blocks on the signal; polls nothing.
pub fn start(conn: &Connection) {
    let conn = conn.clone();
    std::thread::spawn(move || {
        if let Err(error) = watch(&conn) {
            eprintln!("isla-system: watching logind's sleep: {error}");
        }
    });
}

fn logind_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(LOGIND).into()
}

/// Only logind itself may say the machine woke up (or the session locked).
pub(crate) fn from_logind(dbus: &DBusProxy<'_>, message: &Message) -> bool {
    let header = message.header();
    let Some(sender) = header.sender() else { return false };
    dbus.get_name_owner(logind_name()).is_ok_and(|owner| owner.as_str() == sender.as_str())
}

fn watch(conn: &Connection) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    let rule = MatchRule::builder()
        .msg_type(Type::Signal)
        .interface(MANAGER)?
        .path(MANAGER_PATH)?
        .member("PrepareForSleep")?
        .build();
    for message in MessageIterator::for_match_rule(rule, conn, None)? {
        let Ok(message) = message else { continue };
        if !from_logind(&dbus, &message) {
            continue;
        }
        if message.body().deserialize::<bool>().is_ok_and(|start| !start) {
            proto::event("resumed", json!({}));
        }
    }
    Ok(())
}
