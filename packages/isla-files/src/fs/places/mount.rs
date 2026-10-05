//! Mount, unmount and eject: udisks2 block objects over D-Bus, other
//! mounts through fusermount, gio or umount.

use std::path::Path;

use anyhow::{Result, anyhow};
use zbus::blocking::{Connection, Proxy};
use zbus::zvariant::OwnedObjectPath;

use super::udisks::{
    BLOCK, DRIVE, FILESYSTEM, UDISKS, UDISKS_ROOT, bytes_path, dbus_err, managed_objects, mount_points,
    no_options, prop, system_bus,
};
use crate::fs::sys;

/// Mounts the udisks2 block object `device`; returns the mount path.
pub fn mount(device: &str) -> Result<String> {
    let conn = system_bus()?;
    let fs = Proxy::new(&conn, UDISKS, device, FILESYSTEM)?;
    let current: Vec<Vec<u8>> = fs.get_property("MountPoints").unwrap_or_default();
    if let Some(point) = current.into_iter().next() {
        return Ok(bytes_path(point));
    }
    let path: String = fs.call("Mount", &(no_options(),)).map_err(dbus_err)?;
    Ok(path)
}

/// Unmounts `device` (a udisks2 block object, or the path of another
/// mount); with `eject`, unmounts every file system of the drive and
/// ejects it (or powers it off when it cannot eject).
pub fn unmount(device: &str, eject: bool) -> Result<()> {
    if !device.starts_with(UDISKS_ROOT) {
        return unmount_path(device);
    }
    let conn = system_bus()?;
    if !eject {
        return unmount_block(&conn, device);
    }
    let block = Proxy::new(&conn, UDISKS, device, BLOCK)?;
    let drive: OwnedObjectPath = block.get_property("Drive")?;
    if drive.as_str() == "/" {
        return unmount_block(&conn, device);
    }
    eject_drive(&conn, &drive)
}

/// Unmounts every mounted file system of `drive`, then ejects it (or
/// powers it off when it cannot eject).
fn eject_drive(conn: &Connection, drive: &OwnedObjectPath) -> Result<()> {
    for (path, ifaces) in managed_objects(conn)? {
        let (Some(block), Some(fs)) = (ifaces.get(BLOCK), ifaces.get(FILESYSTEM)) else { continue };
        let on_drive = prop::<OwnedObjectPath>(block, "Drive").is_some_and(|d| d == *drive);
        if on_drive && !mount_points(fs).is_empty() {
            unmount_block(conn, path.as_str())?;
        }
    }
    let drive_proxy = Proxy::new(conn, UDISKS, drive.as_str(), DRIVE)?;
    let ejected: zbus::Result<()> = drive_proxy.call("Eject", &(no_options(),));
    if let Err(error) = ejected {
        let can_power_off: bool = drive_proxy.get_property("CanPowerOff").unwrap_or(false);
        if !can_power_off {
            return Err(dbus_err(error));
        }
        drive_proxy.call::<_, _, ()>("PowerOff", &(no_options(),)).map_err(dbus_err)?;
    }
    Ok(())
}

fn unmount_block(conn: &Connection, device: &str) -> Result<()> {
    let fs = Proxy::new(conn, UDISKS, device, FILESYSTEM)?;
    let current: Vec<Vec<u8>> = fs.get_property("MountPoints").unwrap_or_default();
    if current.is_empty() {
        return Ok(());
    }
    fs.call::<_, _, ()>("Unmount", &(no_options(),)).map_err(dbus_err)
}

/// FUSE mounts go through fusermount, gvfs through gio, the rest umount.
fn unmount_path(path: &str) -> Result<()> {
    let mount = sys::mounts().into_iter().find(|m| m.point == Path::new(path));
    let gvfs = path.contains("/gvfs/");
    let commands: Vec<Vec<&str>> = match mount.as_ref().map(|m| m.fstype.as_str()) {
        _ if gvfs => vec![vec!["gio", "mount", "-u", path]],
        Some(fstype) if fstype.starts_with("fuse") => {
            vec![vec!["fusermount3", "-u", path], vec!["fusermount", "-u", path]]
        }
        Some(_) => vec![vec!["umount", path]],
        None => anyhow::bail!("{path} is not mounted"),
    };
    let mut last = String::new();
    for argv in commands {
        match std::process::Command::new(argv[0]).args(&argv[1..]).stdin(std::process::Stdio::null()).output()
        {
            Ok(out) if out.status.success() => return Ok(()),
            Ok(out) => last = String::from_utf8_lossy(&out.stderr).trim().to_owned(),
            Err(e) => last = format!("{}: {}", argv[0], sys::io_msg(&e)),
        }
    }
    Err(anyhow!("{last}"))
}
