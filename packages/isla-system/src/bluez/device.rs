//! One BlueZ device (`org.bluez.Device1`): its name and trust for the
//! agent's calls, and the island's pair, trust and cancel calls.

use zbus::fdo::PropertiesProxy;
use zbus::names::InterfaceName;
use zbus::zvariant::{ObjectPath, OwnedValue};

use super::BLUEZ;
use super::words::bounded;

const DEVICE: &str = "org.bluez.Device1";

async fn property(conn: &zbus::Connection, path: &ObjectPath<'_>, name: &str) -> Option<OwnedValue> {
    let proxy = PropertiesProxy::builder(conn)
        .destination(BLUEZ)
        .ok()?
        .path(path.clone())
        .ok()?
        .build()
        .await
        .ok()?;
    proxy.get(InterfaceName::from_static_str_unchecked(DEVICE), name).await.ok()
}

async fn flag(conn: &zbus::Connection, path: &ObjectPath<'_>, name: &str) -> bool {
    property(conn, path, name).await.and_then(|v| bool::try_from(v).ok()).unwrap_or(false)
}

/// The device's alias, cut to a bounded length. The island makes it safe
/// to show (services/bluetooth/names.js), the same way as every other
/// device name it shows.
pub(super) async fn name(conn: &zbus::Connection, path: &ObjectPath<'_>) -> String {
    let alias =
        property(conn, path, "Alias").await.and_then(|v| String::try_from(v).ok()).unwrap_or_default();
    bounded(&alias)
}

/// AuthorizeService needs no question: the device is paired, trusted and
/// not blocked.
pub(super) async fn trusted(conn: &zbus::Connection, path: &ObjectPath<'_>) -> bool {
    let paired = flag(conn, path, "Paired").await;
    let trusted = flag(conn, path, "Trusted").await;
    let blocked = flag(conn, path, "Blocked").await;
    skips_question(paired, trusted, blocked)
}

pub(super) fn skips_question(paired: bool, trusted: bool, blocked: bool) -> bool {
    paired && trusted && !blocked
}

/// Stops a pairing in progress (the user's Cancel on a display card).
pub(super) async fn cancel_pairing(conn: &zbus::Connection, path: &ObjectPath<'_>) {
    if let Err(error) = conn.call_method(Some(BLUEZ), path, Some(DEVICE), "CancelPairing", &()).await {
        eprintln!("isla-system: CancelPairing: {error}");
    }
}

/// Pairs from this connection, so BlueZ asks this process's own agent
/// even while another one is the default.
pub(super) fn pair(conn: &zbus::blocking::Connection, path: &str) -> zbus::Result<()> {
    conn.call_method(Some(BLUEZ), path, Some(DEVICE), "Pair", &())?;
    Ok(())
}

/// Trusts a device the user just paired, so it reconnects without asking.
pub(super) fn trust(conn: &zbus::blocking::Connection, path: &str) {
    let set = || -> zbus::Result<()> {
        let proxy =
            zbus::blocking::fdo::PropertiesProxy::builder(conn).destination(BLUEZ)?.path(path)?.build()?;
        let value = zbus::zvariant::Value::from(true);
        proxy.set(InterfaceName::from_static_str_unchecked(DEVICE), "Trusted", value)?;
        Ok(())
    };
    if let Err(error) = set() {
        eprintln!("isla-system: Trusted: {error}");
    }
}

pub(super) fn cancel_pairing_now(conn: &zbus::blocking::Connection, path: &str) -> zbus::Result<()> {
    conn.call_method(Some(BLUEZ), path, Some(DEVICE), "CancelPairing", &())?;
    Ok(())
}

/// A PROTOCOL.md error code for a failed Pair.
pub(super) fn pair_error(error: &zbus::Error) -> &'static str {
    let zbus::Error::MethodError(name, _, _) = error else {
        return "failed";
    };
    match name.as_str() {
        "org.bluez.Error.AuthenticationRejected" => "rejected",
        "org.bluez.Error.AuthenticationCanceled" => "cancelled",
        "org.bluez.Error.AuthenticationTimeout" => "timeout",
        "org.bluez.Error.AlreadyExists" => "exists",
        "org.bluez.Error.InProgress" => "busy",
        "org.freedesktop.DBus.Error.UnknownObject" | "org.freedesktop.DBus.Error.UnknownMethod" => "notFound",
        _ => "failed",
    }
}

#[cfg(test)]
mod tests {
    use super::skips_question;

    #[test]
    fn only_a_paired_trusted_unblocked_device_skips_the_question() {
        assert!(skips_question(true, true, false));
        assert!(!skips_question(true, false, false), "paired but not trusted");
        assert!(!skips_question(false, true, false), "trusted but not paired");
        assert!(!skips_question(true, true, true), "blocked");
    }
}
