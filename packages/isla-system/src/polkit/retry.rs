//! Reasons to try registering again while not registered, each on a
//! thread of its own: polkitd's `Authority.Changed` (an agent registered,
//! unregistered or vanished, as another agent does at a switch), and the
//! user's logind `Display` changing (a display session that appears after
//! the island started). Only the owners of polkitd's and logind's names
//! count. Blocks on signals; polls nothing.

use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, MessageIterator};
use zbus::message::{Message, Type};
use zbus::names::{BusName, WellKnownName};

use super::{AUTHORITY, AUTHORITY_PATH, register};
use crate::login;

const LOGIND: &str = "org.freedesktop.login1";
const PROPERTIES: &str = "org.freedesktop.DBus.Properties";

pub fn start(conn: &Connection) {
    let polkit = conn.clone();
    std::thread::spawn(move || {
        let watched = rule(AUTHORITY, AUTHORITY_PATH, "Changed").and_then(|rule| {
            watch(&polkit, rule, |_, message| register::from_polkitd(sender(message).as_deref()))
        });
        if let Err(error) = watched {
            eprintln!("isla-system: polkit: watching polkit's agents: {error}");
        }
    });
    let logind = conn.clone();
    std::thread::spawn(move || {
        let Some(user) = login::user_path(&logind) else {
            eprintln!("isla-system: polkit: no logind user: no retry when the display session appears");
            return;
        };
        let watched = rule(PROPERTIES, &user, "PropertiesChanged").and_then(|rule| {
            watch(&logind, rule, |dbus, message| from_logind(dbus, message) && names_display(message))
        });
        if let Err(error) = watched {
            eprintln!("isla-system: polkit: watching the display session: {error}");
        }
    });
}

fn rule<'a>(interface: &'a str, path: &'a str, member: &'a str) -> zbus::Result<MatchRule<'a>> {
    Ok(MatchRule::builder().msg_type(Type::Signal).interface(interface)?.path(path)?.member(member)?.build())
}

/// Tries again on every message of `rule` that `counts`.
fn watch(
    conn: &Connection,
    rule: MatchRule<'_>,
    counts: impl Fn(&DBusProxy<'_>, &Message) -> bool,
) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    for message in MessageIterator::for_match_rule(rule, conn, None)? {
        let Ok(message) = message else { continue };
        if counts(&dbus, &message) {
            register::again(conn, &dbus);
        }
    }
    Ok(())
}

fn sender(message: &Message) -> Option<String> {
    message.header().sender().map(|s| s.to_string())
}

fn from_logind(dbus: &DBusProxy<'_>, message: &Message) -> bool {
    let name: BusName<'_> = WellKnownName::from_static_str_unchecked(LOGIND).into();
    let owner = dbus.get_name_owner(name).ok().map(|o| o.to_string());
    owner.is_some() && owner == sender(message)
}

/// A User's PropertiesChanged that changes or invalidates `Display`.
fn names_display(message: &Message) -> bool {
    type Changed = (String, std::collections::HashMap<String, zbus::zvariant::OwnedValue>, Vec<String>);
    message.body().deserialize::<Changed>().is_ok_and(|(iface, changed, invalidated)| {
        iface == "org.freedesktop.login1.User"
            && (changed.contains_key("Display") || invalidated.iter().any(|p| p == "Display"))
    })
}
