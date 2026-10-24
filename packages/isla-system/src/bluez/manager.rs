//! The agent's registration with `org.bluez.AgentManager1`: at start, every
//! time bluetoothd (re)appears on the bus, and as default only when asked
//! (PROTOCOL.md, "Registration"). Blocks on NameOwnerChanged; polls nothing.

use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Mutex, MutexGuard, PoisonError};

use serde_json::json;
use zbus::blocking::Connection;
use zbus::blocking::fdo::DBusProxy;
use zbus::names::{BusName, WellKnownName};
use zbus::zvariant::ObjectPath;

use super::{AGENT_PATH, BLUEZ};
use crate::proto;

const CAPABILITY: &str = "KeyboardDisplay";
const MANAGER: &str = "org.bluez.AgentManager1";

/// bluetoothd's unique name, the only caller the agent answers.
static OWNER: Mutex<Option<String>> = Mutex::new(None);
static REGISTERED: AtomicBool = AtomicBool::new(false);
static DEFAULT: AtomicBool = AtomicBool::new(false);

pub(super) fn owner() -> MutexGuard<'static, Option<String>> {
    OWNER.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Whether a call from `sender` may reach the island: only from bluetoothd
/// (`owner`, the unique name owning org.bluez), never while none owns it.
pub(super) fn allowed(owner: Option<&str>, sender: Option<&str>) -> bool {
    matches!((owner, sender), (Some(o), Some(s)) if o == s)
}

/// The agent is registered with BlueZ now.
pub(super) fn registered() -> bool {
    REGISTERED.load(Ordering::SeqCst)
}

fn announce() {
    let registered = REGISTERED.load(Ordering::SeqCst);
    let default = registered && DEFAULT.load(Ordering::SeqCst);
    proto::event("agent", json!({ "registered": registered, "default": default }));
}

fn path() -> ObjectPath<'static> {
    ObjectPath::from_static_str_unchecked(AGENT_PATH)
}

fn register_agent(conn: &Connection) -> zbus::Result<()> {
    match conn.call_method(Some(BLUEZ), "/org/bluez", Some(MANAGER), "RegisterAgent", &(path(), CAPABILITY)) {
        Err(zbus::Error::MethodError(name, _, _)) if name.as_str() == "org.bluez.Error.AlreadyExists" => {
            Ok(())
        }
        other => other.map(|_| ()),
    }
}

fn request_default(conn: &Connection) -> zbus::Result<()> {
    conn.call_method(Some(BLUEZ), "/org/bluez", Some(MANAGER), "RequestDefaultAgent", &(path(),))?;
    Ok(())
}

fn unregister_agent(conn: &Connection) -> zbus::Result<()> {
    conn.call_method(Some(BLUEZ), "/org/bluez", Some(MANAGER), "UnregisterAgent", &(path(),))?;
    Ok(())
}

fn bluez_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(BLUEZ).into()
}

/// Registers with the bluetoothd that owns org.bluez now, as default when
/// asked. Never takes the default otherwise: one bluetoothd has a single
/// default agent, and another shell may hold it.
fn register(conn: &Connection, dbus: &DBusProxy<'_>) {
    *owner() = dbus.get_name_owner(bluez_name()).ok().map(|o| o.to_string());
    let result = register_agent(conn)
        .and_then(|()| if DEFAULT.load(Ordering::SeqCst) { request_default(conn) } else { Ok(()) });
    if let Err(error) = &result {
        eprintln!("isla-system: registering the agent: {error}");
    }
    REGISTERED.store(result.is_ok(), Ordering::SeqCst);
    announce();
}

/// Follows org.bluez's owner for the life of the process: registers when
/// it appears, forgets the agent when it goes.
pub(super) fn watch(conn: &Connection, default: bool) -> zbus::Result<()> {
    DEFAULT.store(default, Ordering::SeqCst);
    let dbus = DBusProxy::new(conn)?;
    // Subscribed before the first look, so an owner change in between is
    // never missed.
    let changes = dbus.receive_name_owner_changed_with_args(&[(0, BLUEZ)])?;
    if dbus.name_has_owner(bluez_name())? {
        register(conn, &dbus);
    } else {
        announce();
    }
    for signal in changes {
        let Ok(args) = signal.args() else { continue };
        if args.new_owner().is_some() {
            register(conn, &dbus);
        } else {
            *owner() = None;
            REGISTERED.store(false, Ordering::SeqCst);
            announce();
        }
    }
    Ok(())
}

/// BlueZ released the agent (it unregistered it itself).
pub(super) fn released() {
    REGISTERED.store(false, Ordering::SeqCst);
    announce();
}

/// The island's `agent {default}`: takes the default, or gives it up by
/// registering again as a plain agent (BlueZ has no call to give it back).
pub(super) fn set_default(conn: &Connection, default: bool) -> zbus::Result<()> {
    DEFAULT.store(default, Ordering::SeqCst);
    if !REGISTERED.load(Ordering::SeqCst) {
        announce();
        return Ok(());
    }
    let result = if default {
        request_default(conn)
    } else {
        unregister_agent(conn).and_then(|()| register_agent(conn))
    };
    REGISTERED.store(result.is_ok() || default, Ordering::SeqCst);
    announce();
    result
}

/// The island went away: the agent leaves BlueZ before the process does.
pub(super) fn leave(conn: &Connection) {
    if REGISTERED.swap(false, Ordering::SeqCst) {
        let _ = unregister_agent(conn);
    }
}

#[cfg(test)]
mod tests {
    use super::allowed;

    #[test]
    fn only_bluetoothd_may_call_the_agent() {
        assert!(allowed(Some(":1.7"), Some(":1.7")));
        assert!(!allowed(Some(":1.7"), Some(":1.42")), "another client on the bus");
        assert!(!allowed(Some(":1.7"), None), "a call with no sender");
        assert!(!allowed(None, Some(":1.7")), "nobody owns org.bluez");
        assert!(!allowed(None, None));
    }
}
