//! logind on the system bus: the session's Lock signal and LockedHint,
//! PrepareForSleep, the "idle" in BlockInhibited (systemd's inhibitors),
//! and the calls the machine asks for: lock the session, hold or release
//! the sleep delay inhibitor.

use std::sync::mpsc::Sender;

use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, Proxy};
use zbus::message::Message;
use zbus::names::BusName;
use zbus::zvariant::{OwnedFd, OwnedObjectPath};

use crate::machine::Event;

mod watch;

pub(crate) const LOGIND: &str = "org.freedesktop.login1";
pub(crate) const PATH: &str = "/org/freedesktop/login1";
pub(crate) const MANAGER: &str = "org.freedesktop.login1.Manager";
pub(crate) const SESSION: &str = "org.freedesktop.login1.Session";

pub struct Login {
    conn: Connection,
    session: OwnedObjectPath,
    session_id: String,
    inhibitor: Option<OwnedFd>,
}

pub(crate) fn manager(conn: &Connection) -> zbus::Result<Proxy<'static>> {
    Proxy::new(conn, LOGIND, PATH, MANAGER)
}

/// Only logind itself may lock the session, put it to sleep or inhibit idle.
pub(crate) fn from_logind(dbus: &DBusProxy<'_>, message: &Message) -> bool {
    let header = message.header();
    let Some(sender) = header.sender() else { return false };
    let name = BusName::try_from(LOGIND).expect("a bus name");
    dbus.get_name_owner(name).is_ok_and(|owner| owner.as_str() == sender.as_str())
}

impl Login {
    pub fn connect() -> zbus::Result<Login> {
        let conn = Connection::system()?;
        let wanted = std::env::var("XDG_SESSION_ID").ok().filter(|v| !v.is_empty());
        let session: OwnedObjectPath =
            manager(&conn)?.call("GetSession", &(wanted.as_deref().unwrap_or("auto"),))?;
        let session_id: String = Proxy::new(&conn, LOGIND, session.as_str(), SESSION)?.get_property("Id")?;
        Ok(Login { conn, session, session_id, inhibitor: None })
    }

    /// What `loginctl lock-session` does: logind's Lock signal follows.
    pub fn lock_session(&self) {
        let call =
            manager(&self.conn).and_then(|m| m.call_method("LockSession", &(self.session_id.as_str(),)));
        if let Err(error) = call {
            eprintln!("isla-idle: locking the session: {error}");
        }
    }

    pub fn hold_sleep(&mut self) {
        if self.inhibitor.is_some() {
            return;
        }
        let args = ("sleep", "Isla idle", "Lock the screen before sleep", "delay");
        match manager(&self.conn).and_then(|m| m.call::<_, _, OwnedFd>("Inhibit", &args)) {
            Ok(fd) => self.inhibitor = Some(fd),
            Err(error) => eprintln!("isla-idle: sleep inhibitor: {error}"),
        }
    }

    pub fn release_sleep(&mut self) {
        self.inhibitor = None;
    }

    /// The watchers, each on its own thread; they only send events.
    pub fn watch(&self, tx: &Sender<Event>) {
        let (conn, path) = (self.conn.clone(), self.session.to_string());
        let sender = tx.clone();
        std::thread::spawn(move || watch::report("session", watch::session(&conn, &path, &sender)));
        let (conn, sender) = (self.conn.clone(), tx.clone());
        std::thread::spawn(move || watch::report("sleep", watch::sleep(&conn, &sender)));
        let (conn, sender) = (self.conn.clone(), tx.clone());
        // Not fatal: a logind without BlockInhibited only loses systemd's inhibitors.
        std::thread::spawn(move || {
            if let Err(error) = watch::inhibitors(&conn, &sender) {
                eprintln!("isla-idle: systemd's idle inhibitors are not followed: {error}");
            }
        });
    }
}
