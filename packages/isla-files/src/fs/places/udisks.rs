//! udisks2 over the system D-Bus: interface names, object and property
//! helpers, error messages and the drive change watcher.

use std::collections::HashMap;

use anyhow::{Context, Result, anyhow};
use zbus::blocking::{Connection, Proxy};
use zbus::zvariant::{OwnedObjectPath, OwnedValue};

pub(super) const UDISKS: &str = "org.freedesktop.UDisks2";
pub(super) const UDISKS_ROOT: &str = "/org/freedesktop/UDisks2";
pub(super) const BLOCK: &str = "org.freedesktop.UDisks2.Block";
pub(super) const FILESYSTEM: &str = "org.freedesktop.UDisks2.Filesystem";
pub(super) const DRIVE: &str = "org.freedesktop.UDisks2.Drive";

pub(super) type Props = HashMap<String, OwnedValue>;
pub(super) type Objects = HashMap<OwnedObjectPath, HashMap<String, Props>>;

pub(super) fn system_bus() -> Result<Connection> {
    Connection::system().context("no system bus")
}

pub(super) fn managed_objects(conn: &Connection) -> Result<Objects> {
    let proxy = Proxy::new(conn, UDISKS, UDISKS_ROOT, "org.freedesktop.DBus.ObjectManager")?;
    Ok(proxy.call("GetManagedObjects", &())?)
}

pub(super) fn prop<T: TryFrom<OwnedValue>>(props: &Props, key: &str) -> Option<T> {
    props.get(key).and_then(|v| v.try_clone().ok()).and_then(|v| T::try_from(v).ok())
}

/// A `ay` property holding a NUL-terminated path.
pub(super) fn bytes_path(bytes: Vec<u8>) -> String {
    let end = bytes.iter().position(|b| *b == 0).unwrap_or(bytes.len());
    String::from_utf8_lossy(&bytes[..end]).into_owned()
}

pub(super) fn mount_points(fs: &Props) -> Vec<String> {
    prop::<Vec<Vec<u8>>>(fs, "MountPoints").unwrap_or_default().into_iter().map(bytes_path).collect()
}

pub(super) fn no_options() -> HashMap<&'static str, zbus::zvariant::Value<'static>> {
    HashMap::new()
}

/// udisks2 errors carry a long D-Bus name; the message is what users read.
pub(super) fn dbus_err(error: zbus::Error) -> anyhow::Error {
    match error {
        zbus::Error::MethodError(_, Some(message), _) => anyhow!("{message}"),
        other => anyhow!("{other}"),
    }
}

/// Watches udisks2 for drives and file systems coming and going (its own
/// thread, blocking on the system bus).
pub fn watch_udisks() {
    let result = (|| -> Result<()> {
        let conn = system_bus()?;
        let manager = Proxy::new(&conn, UDISKS, UDISKS_ROOT, "org.freedesktop.DBus.ObjectManager")?;
        for _signal in manager.receive_all_signals()? {
            crate::fs::watch::places_changed();
        }
        Ok(())
    })();
    if let Err(error) = result {
        eprintln!("isla-files: not watching udisks2: {error:#}");
    }
}
