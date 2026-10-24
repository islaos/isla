//! The agent's registration with polkitd (`Authority.RegisterAuthenticationAgent`)
//! for the user's display session: at start, every time polkitd
//! (re)appears on the bus, and, while not registered, whenever retry.rs
//! sees a reason (polkit's agents or the user's display session changed).
//! A refusal is logged once. polkitd going away withdraws every open
//! request: their cookies died with it. Blocks on signals; polls nothing.

use std::collections::HashMap;
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Mutex, MutexGuard, PoisonError};

use serde_json::json;
use zbus::blocking::Connection;
use zbus::blocking::fdo::DBusProxy;
use zbus::names::{BusName, WellKnownName};
use zbus::zvariant::Value;

use super::{AGENT_PATH, AUTHORITY, AUTHORITY_PATH, POLKIT, queue, retry};
use crate::{login, proto};

/// polkitd's unique name, the only caller the agent answers.
static OWNER: Mutex<Option<String>> = Mutex::new(None);
/// The session the agent registered for, to unregister it; held while
/// (un)registering, so two attempts never overlap.
static SESSION: Mutex<Option<String>> = Mutex::new(None);
static REGISTERED: AtomicBool = AtomicBool::new(false);
static LOGGED: AtomicBool = AtomicBool::new(false);

fn lock<T>(m: &'static Mutex<T>) -> MutexGuard<'static, T> {
    m.lock().unwrap_or_else(PoisonError::into_inner)
}

/// Whether a call from `sender` comes from polkitd (the unique name owning
/// org.freedesktop.PolicyKit1 now), never while none owns it.
pub fn from_polkitd(sender: Option<&str>) -> bool {
    allowed(lock(&OWNER).as_deref(), sender)
}

fn allowed(owner: Option<&str>, sender: Option<&str>) -> bool {
    matches!((owner, sender), (Some(o), Some(s)) if o == s)
}

fn announce() {
    proto::event("polkitAgent", json!({ "registered": REGISTERED.load(Ordering::SeqCst) }));
}

type Subject<'a> = (&'static str, HashMap<&'static str, Value<'a>>);

/// polkit's unix-session subject.
fn subject(session: &str) -> Subject<'_> {
    ("unix-session", HashMap::from([("session-id", Value::from(session))]))
}

/// `RegisterAuthenticationAgent(subject, locale, object_path)`: polkitd
/// declares the path a string (`(sa{sv})ss`), and GDBus refuses an `o`.
/// The C locale: polkitd's messages in English, as the island is.
fn register_body(session: &str) -> (Subject<'_>, &'static str, &'static str) {
    (subject(session), "C", AGENT_PATH)
}

/// `UnregisterAuthenticationAgent(subject, object_path)`: `(sa{sv})s`.
fn unregister_body(session: &str) -> (Subject<'_>, &'static str) {
    (subject(session), AGENT_PATH)
}

fn polkit_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(POLKIT).into()
}

/// Registers with the polkitd that owns its name now. `again`: only if not
/// registered yet (the retry on `Changed`, which our own registration also
/// sends), checked under the lock so it never races the first attempt.
fn register(conn: &Connection, dbus: &DBusProxy<'_>, again: bool) {
    let mut session = lock(&SESSION);
    if again && REGISTERED.load(Ordering::SeqCst) {
        return;
    }
    *lock(&OWNER) = dbus.get_name_owner(polkit_name()).ok().map(|o| o.to_string());
    let result =
        login::display_session_id(conn).ok_or_else(|| "no display session".to_owned()).and_then(|id| {
            let body = register_body(&id);
            match conn.call_method(
                Some(POLKIT),
                AUTHORITY_PATH,
                Some(AUTHORITY),
                "RegisterAuthenticationAgent",
                &body,
            ) {
                Ok(_) => Ok(id),
                Err(error) => Err(proto::bus_message(&error)),
            }
        });
    match result {
        Ok(id) => {
            *session = Some(id);
            REGISTERED.store(true, Ordering::SeqCst);
            LOGGED.store(false, Ordering::SeqCst);
        }
        Err(error) => {
            REGISTERED.store(false, Ordering::SeqCst);
            if !LOGGED.swap(true, Ordering::SeqCst) {
                eprintln!(
                    "isla-system: polkit: not registered ({error}); trying again when polkit's agents or the display session change"
                );
            }
        }
    }
    announce();
}

/// polkitd left: its requests and the registration are gone.
fn lost() {
    *lock(&OWNER) = None;
    *lock(&SESSION) = None;
    REGISTERED.store(false, Ordering::SeqCst);
    queue::table().withdraw_all();
    announce();
}

/// Follows polkitd's owner for the life of the process: registers when it
/// appears, forgets the registration and its requests when it goes.
pub fn watch(conn: &Connection) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    // Subscribed before the first look, so an owner change in between is
    // never missed.
    let changes = dbus.receive_name_owner_changed_with_args(&[(0, POLKIT)])?;
    retry::start(conn);
    if dbus.name_has_owner(polkit_name())? {
        register(conn, &dbus, true);
    } else {
        announce();
    }
    for signal in changes {
        let Ok(args) = signal.args() else { continue };
        if args.new_owner().is_some() {
            // A new polkitd knows no agent: always register with it.
            register(conn, &dbus, false);
        } else {
            lost();
        }
    }
    Ok(())
}

/// Registers if not registered yet: retry.rs's reasons.
pub fn again(conn: &Connection, dbus: &DBusProxy<'_>) {
    if !REGISTERED.load(Ordering::SeqCst) {
        register(conn, dbus, true);
    }
}

/// The island went away: the agent leaves polkitd before the process does.
pub fn leave(conn: &Connection) {
    let mut session = lock(&SESSION);
    if REGISTERED.swap(false, Ordering::SeqCst)
        && let Some(id) = session.take()
    {
        let body = unregister_body(&id);
        let _ = conn.call_method(
            Some(POLKIT),
            AUTHORITY_PATH,
            Some(AUTHORITY),
            "UnregisterAuthenticationAgent",
            &body,
        );
    }
}

#[cfg(test)]
mod tests {
    use zbus::Message;

    use super::*;

    fn call(method: &str) -> zbus::message::Builder<'_> {
        Message::method_call(AUTHORITY_PATH, method).unwrap().interface(AUTHORITY).unwrap()
    }

    /// The body's signature as the header carries it on the wire (no outer
    /// parentheses): what polkitd's GDBus checks.
    #[test]
    fn the_calls_carry_polkits_own_signatures() {
        let register = call("RegisterAuthenticationAgent").build(&register_body("3")).unwrap();
        assert_eq!(register.header().signature().to_string_no_parens(), "(sa{sv})ss");
        let unregister = call("UnregisterAuthenticationAgent").build(&unregister_body("3")).unwrap();
        assert_eq!(unregister.header().signature().to_string_no_parens(), "(sa{sv})s");
    }

    #[test]
    fn only_polkitd_may_call_the_agent() {
        assert!(allowed(Some(":1.5"), Some(":1.5")));
        assert!(!allowed(Some(":1.5"), Some(":1.99")), "another client on the bus");
        assert!(!allowed(Some(":1.5"), None), "a call with no sender");
        assert!(!allowed(None, Some(":1.5")), "nobody owns org.freedesktop.PolicyKit1");
        assert!(!allowed(None, None));
    }
}
