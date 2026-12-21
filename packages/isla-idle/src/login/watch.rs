//! The watchers of login/: each follows one logind signal and only sends events.

use std::sync::mpsc::Sender;

use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, MessageIterator, Proxy};
use zbus::fdo::PropertiesChanged;
use zbus::message::{Message, Type};

use super::{LOGIND, MANAGER, PATH, SESSION, from_logind, manager};
use crate::machine::Event;

pub(super) fn report(what: &str, result: zbus::Result<()>) {
    // Without logind's signals the daemon is deaf: end, and systemd restarts it.
    eprintln!("isla-idle: watching logind's {what}: {result:?}");
    std::process::exit(1);
}

fn signals(
    conn: &Connection,
    path: &str,
    iface: Option<&str>,
    member: Option<&str>,
) -> zbus::Result<MessageIterator> {
    let mut rule = MatchRule::builder().msg_type(Type::Signal).path(path)?;
    if let Some(i) = iface {
        rule = rule.interface(i)?;
    }
    if let Some(m) = member {
        rule = rule.member(m)?;
    }
    MessageIterator::for_match_rule(rule.build(), conn, None)
}

pub(super) fn session(conn: &Connection, path: &str, tx: &Sender<Event>) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    let messages = signals(conn, path, None, None)?;
    let proxy = Proxy::new(conn, LOGIND, path.to_owned(), SESSION)?;
    let _ = tx.send(Event::Locked(proxy.get_property("LockedHint")?));
    for message in messages.flatten().filter(|m| from_logind(&dbus, m)) {
        session_message(&message, &proxy, tx)?;
    }
    Ok(())
}

fn session_message(message: &Message, proxy: &Proxy<'_>, tx: &Sender<Event>) -> zbus::Result<()> {
    let header = message.header();
    match header.member().map(|m| m.as_str()) {
        Some("Lock") => drop(tx.send(Event::Lock)),
        Some("PropertiesChanged") if hint_changed(message) => {
            let _ = tx.send(Event::Locked(proxy.get_property("LockedHint")?));
        }
        _ => {}
    }
    Ok(())
}

/// Whether a PropertiesChanged of the session touches its LockedHint.
fn hint_changed(message: &Message) -> bool {
    let Some(changed) = PropertiesChanged::from_message(message.clone()) else { return false };
    let Ok(args) = changed.args() else { return false };
    args.interface_name().as_str() == SESSION && args.changed_properties().contains_key("LockedHint")
        || args.invalidated_properties().contains(&"LockedHint")
}

pub(super) fn sleep(conn: &Connection, tx: &Sender<Event>) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    for message in signals(conn, PATH, Some(MANAGER), Some("PrepareForSleep"))?.flatten() {
        if from_logind(&dbus, &message)
            && let Ok(start) = message.body().deserialize::<bool>()
        {
            let _ = tx.send(Event::Sleep(start));
        }
    }
    Ok(())
}

pub(super) fn inhibitors(conn: &Connection, tx: &Sender<Event>) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    let messages = signals(conn, PATH, Some("org.freedesktop.DBus.Properties"), Some("PropertiesChanged"))?;
    let proxy = manager(conn)?;
    let mut last = None;
    let mut report = |tx: &Sender<Event>| -> zbus::Result<()> {
        let blocked: String = proxy.get_property("BlockInhibited")?;
        let idle = blocked.split(':').any(|what| what == "idle");
        if last != Some(idle) {
            last = Some(idle);
            let _ = tx.send(Event::SystemdInhibit(idle));
        }
        Ok(())
    };
    report(tx)?;
    for _ in messages.flatten().filter(|m| from_logind(&dbus, m)) {
        report(tx)?;
    }
    Ok(())
}
