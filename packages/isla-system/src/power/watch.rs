//! The daemon's `ProfileReleased` signal: our holds it ends are forgotten and
//! announced.

use serde_json::json;
use zbus::MatchRule;
use zbus::blocking::fdo::DBusProxy;
use zbus::blocking::{Connection, MessageIterator};
use zbus::message::{Message, Type};
use zbus::names::{BusName, WellKnownName};

use super::holds::holds;
use super::{PPD, PPD_PATH};
use crate::proto;

fn ppd_name() -> BusName<'static> {
    WellKnownName::from_static_str_unchecked(PPD).into()
}

/// Only the daemon itself may end a hold.
fn from_ppd(dbus: &DBusProxy<'_>, message: &Message) -> bool {
    let header = message.header();
    let Some(sender) = header.sender() else { return false };
    dbus.get_name_owner(ppd_name()).is_ok_and(|owner| owner.as_str() == sender.as_str())
}

/// The daemon releases every hold when someone picks a profile by hand:
/// ours are forgotten and announced. Blocks on the signal; polls nothing.
pub fn watch(conn: &Connection) -> zbus::Result<()> {
    let dbus = DBusProxy::new(conn)?;
    let rule = MatchRule::builder()
        .msg_type(Type::Signal)
        .interface(PPD)?
        .path(PPD_PATH)?
        .member("ProfileReleased")?
        .build();
    for message in MessageIterator::for_match_rule(rule, conn, None)? {
        let Ok(message) = message else { continue };
        if !from_ppd(&dbus, &message) {
            continue;
        }
        let Ok(cookie) = message.body().deserialize::<u32>() else { continue };
        if holds().take(cookie) {
            proto::event("released", json!({ "cookie": cookie }));
        }
    }
    Ok(())
}
