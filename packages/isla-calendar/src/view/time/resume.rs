//! logind's PrepareForSleep(false) on the system bus, the resume: rings the
//! boundary thread so the live meeting is right at once, not at the wall
//! timer's own wakeup.

use zbus::MatchRule;
use zbus::blocking::{Connection, MessageIterator};
use zbus::message::Type;

/// Watches on its own thread; without a system bus (or logind) it logs
/// once and the wall timer alone covers a resume.
pub fn watch(resumed: fn()) {
    std::thread::spawn(move || {
        if let Err(error) = listen(resumed) {
            eprintln!("isla-calendar: no resume watch: {error}");
        }
    });
}

fn listen(resumed: fn()) -> anyhow::Result<()> {
    let connection = Connection::system()?;
    let rule = MatchRule::builder()
        .msg_type(Type::Signal)
        .sender("org.freedesktop.login1")?
        .path("/org/freedesktop/login1")?
        .interface("org.freedesktop.login1.Manager")?
        .member("PrepareForSleep")?
        .build();
    for message in MessageIterator::for_match_rule(rule, &connection, Some(8))? {
        let start: bool = message?.body().deserialize()?;
        if !start {
            resumed();
        }
    }
    Ok(())
}
