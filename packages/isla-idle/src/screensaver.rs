//! `org.freedesktop.ScreenSaver` on the session bus, the inhibit API
//! browsers, players and games call: `Inhibit` hands out a cookie,
//! `UnInhibit` returns it, and an app that leaves the bus loses its
//! cookies. While any is held the machine gets `DbusInhibit(true)`.

use std::collections::HashMap;
use std::sync::mpsc::Sender;
use std::sync::{Arc, Mutex};

use zbus::blocking::Connection;
use zbus::blocking::fdo::DBusProxy;
use zbus::message::Header;

use crate::machine::Event;

const NAME: &str = "org.freedesktop.ScreenSaver";

/// The held cookies and who holds them.
#[derive(Default)]
pub struct Cookies {
    next: u32,
    held: HashMap<u32, String>,
}

impl Cookies {
    pub fn add(&mut self, sender: &str) -> u32 {
        self.next += 1;
        self.held.insert(self.next, sender.to_owned());
        self.next
    }

    pub fn remove(&mut self, cookie: u32) {
        self.held.remove(&cookie);
    }

    pub fn drop_sender(&mut self, sender: &str) {
        self.held.retain(|_, who| who != sender);
    }

    pub fn any(&self) -> bool {
        !self.held.is_empty()
    }
}

#[derive(Clone)]
struct Service {
    cookies: Arc<Mutex<Cookies>>,
    tx: Sender<Event>,
}

impl Service {
    fn changed(&self, cookies: &Cookies) {
        let _ = self.tx.send(Event::DbusInhibit(cookies.any()));
    }
}

#[zbus::interface(name = "org.freedesktop.ScreenSaver")]
impl Service {
    fn inhibit(&self, _application: &str, _reason: &str, #[zbus(header)] header: Header<'_>) -> u32 {
        let sender = header.sender().map(|s| s.to_string()).unwrap_or_default();
        let mut cookies = self.cookies.lock().unwrap_or_else(|e| e.into_inner());
        let cookie = cookies.add(&sender);
        self.changed(&cookies);
        cookie
    }

    fn un_inhibit(&self, cookie: u32) {
        let mut cookies = self.cookies.lock().unwrap_or_else(|e| e.into_inner());
        cookies.remove(cookie);
        self.changed(&cookies);
    }

    fn get_active(&self) -> bool {
        false
    }
}

/// Serves the API at both paths clients use, and drops the cookies of
/// clients that disconnect. A name another daemon holds is only reported.
pub fn start(tx: Sender<Event>) {
    std::thread::spawn(move || {
        if let Err(error) = serve(&tx) {
            eprintln!("isla-idle: ScreenSaver service: {error}");
        }
    });
}

fn serve(tx: &Sender<Event>) -> zbus::Result<()> {
    let service = Service { cookies: Arc::default(), tx: tx.clone() };
    let conn = zbus::blocking::connection::Builder::session()?
        .name(NAME)?
        .serve_at("/org/freedesktop/ScreenSaver", service.clone())?
        .serve_at("/ScreenSaver", service.clone())?
        .build()?;
    follow_clients(&conn, &service)
}

fn follow_clients(conn: &Connection, service: &Service) -> zbus::Result<()> {
    for change in DBusProxy::new(conn)?.receive_name_owner_changed()? {
        let Ok(args) = change.args() else { continue };
        if args.new_owner().is_none() {
            let mut cookies = service.cookies.lock().unwrap_or_else(|e| e.into_inner());
            let had = cookies.any();
            cookies.drop_sender(args.name().as_str());
            if had {
                service.changed(&cookies);
            }
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cookies_are_unique_and_held_until_returned() {
        let mut c = Cookies::default();
        let (a, b) = (c.add(":1.5"), c.add(":1.6"));
        assert_ne!(a, b);
        assert!(c.any());
        c.remove(a);
        assert!(c.any());
        c.remove(b);
        assert!(!c.any());
    }

    #[test]
    fn a_client_leaving_drops_only_its_cookies() {
        let mut c = Cookies::default();
        c.add(":1.5");
        c.add(":1.5");
        let other = c.add(":1.6");
        c.drop_sender(":1.5");
        assert!(c.any());
        c.remove(other);
        assert!(!c.any());
    }
}
