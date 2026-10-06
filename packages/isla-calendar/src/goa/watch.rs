//! Watches GOA's signals (InterfacesAdded, InterfacesRemoved,
//! PropertiesChanged under /org/gnome/OnlineAccounts) and calls back once
//! per burst.

use std::sync::mpsc;
use std::time::Duration;

use zbus::MatchRule;
use zbus::blocking::MessageIterator;
use zbus::message::Type;

/// GOA sends several signals per change; they are taken as one.
const QUIET: Duration = Duration::from_millis(300);

pub fn start(changed: fn()) {
    let (tx, rx) = mpsc::channel::<()>();
    std::thread::spawn(move || {
        if let Err(error) = listen(&tx) {
            eprintln!("isla-calendar: GOA watch stopped: {error}");
        }
    });
    std::thread::spawn(move || {
        while rx.recv().is_ok() {
            while rx.recv_timeout(QUIET).is_ok() {}
            changed();
        }
    });
}

fn listen(tx: &mpsc::Sender<()>) -> anyhow::Result<()> {
    let connection = super::connection()?;
    let rule = MatchRule::builder().msg_type(Type::Signal).path_namespace(super::ROOT)?.build();
    let messages = MessageIterator::for_match_rule(rule, &connection, Some(64))?;
    for message in messages {
        message?;
        if tx.send(()).is_err() {
            break;
        }
    }
    Ok(())
}
