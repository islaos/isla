//! GameMode's clients on the session bus: who gamemoded is optimising,
//! announced at start and after every change. Never starts gamemoded: it
//! only talks to the daemon's unique name while one owns
//! com.feralinteractive.GameMode. PROTOCOL.md, "GameMode".

use std::sync::mpsc::{Sender, channel};

use serde_json::{Value, json};
use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::proxy::{Builder, Proxy};
use zbus::blocking::{Connection, MessageIterator};
use zbus::message::Type;
use zbus::names::{BusName, WellKnownName};
use zbus::proxy::CacheProperties;
use zbus::zvariant::OwnedObjectPath;

use crate::proto;

const NAME: &str = "com.feralinteractive.GameMode";
const PATH: &str = "/com/feralinteractive/GameMode";
const GAME: &str = "com.feralinteractive.GameMode.Game";

/// Watches GameMode for the life of the process; without a session bus it
/// logs and announces nothing.
pub fn start() {
    std::thread::spawn(|| {
        let conn = match Connection::session() {
            Ok(conn) => conn,
            Err(error) => return eprintln!("isla-system: session bus: {error}"),
        };
        if let Err(error) = watch(&conn) {
            eprintln!("isla-system: watching GameMode: {error}");
        }
    });
}

fn gamemode_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(NAME).into()
}

/// Every item of `changes` wakes the announcer.
fn forward<I: Iterator + Send + 'static>(changes: I, wake: Sender<()>) {
    std::thread::spawn(move || {
        for _ in changes {
            if wake.send(()).is_err() {
                break;
            }
        }
    });
}

/// Match rules, not calls, so a host without gamemoded never starts one.
/// Subscribed before the first look, so no change in between is missed.
fn watch(conn: &Connection) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    let owners = dbus.receive_name_owner_changed_with_args(&[(0, NAME)])?;
    let rule = MatchRule::builder().msg_type(Type::Signal).interface(NAME)?.path(PATH)?.build();
    let games = MessageIterator::for_match_rule(rule, conn, None)?;
    let (wake, woken) = channel();
    forward(owners, wake.clone());
    forward(games, wake);
    let mut last: Option<Value> = None;
    loop {
        match clients(conn, &dbus) {
            Ok(now) if last.as_ref() != Some(&now) => {
                proto::event("gamemode", json!({ "clients": now }));
                last = Some(now);
            }
            Ok(_) => {}
            Err(error) => eprintln!("isla-system: listing GameMode's clients: {error}"),
        }
        if woken.recv().is_err() {
            return Ok(());
        }
        // A burst of changes is one look.
        while woken.try_recv().is_ok() {}
    }
}

fn proxy<'a>(conn: &Connection, owner: &'a str, path: &'a str, iface: &'a str) -> zbus::Result<Proxy<'a>> {
    Builder::new(conn)
        .destination(owner)?
        .path(path)?
        .interface(iface)?
        .cache_properties(CacheProperties::No)
        .build()
}

/// `[{pid, exe}]`, empty while nobody owns the name. Calls go to the
/// owner's unique name, which D-Bus never activates.
fn clients(conn: &Connection, dbus: &DBusProxy<'_>) -> zbus::Result<Value> {
    let Ok(owner) = dbus.get_name_owner(gamemode_name()) else { return Ok(json!([])) };
    let owner = owner.to_string();
    let games: Vec<(i32, OwnedObjectPath)> = proxy(conn, &owner, PATH, NAME)?.call("ListGames", &())?;
    let mut clients = Vec::with_capacity(games.len());
    for (pid, path) in games {
        // A game that left since the list is no client.
        let Ok(exe) = proxy(conn, &owner, path.as_str(), GAME)?.get_property::<String>("Executable") else {
            continue;
        };
        clients.push(json!({ "pid": pid, "exe": exe }));
    }
    Ok(Value::Array(clients))
}
