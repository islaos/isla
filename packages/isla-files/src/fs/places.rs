//! The sidebar: home, recent, XDG user directories, removable drives
//! (udisks2 over D-Bus), other user mounts (mountinfo) and the trash.
//! Also mount, unmount and eject.

use std::collections::HashMap;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result, anyhow};
use serde_json::{Value, json};
use zbus::blocking::{Connection, Proxy};
use zbus::zvariant::{OwnedObjectPath, OwnedValue};

use super::sys;
use crate::entry::home;

const UDISKS: &str = "org.freedesktop.UDisks2";
const UDISKS_ROOT: &str = "/org/freedesktop/UDisks2";
const BLOCK: &str = "org.freedesktop.UDisks2.Block";
const FILESYSTEM: &str = "org.freedesktop.UDisks2.Filesystem";
const DRIVE: &str = "org.freedesktop.UDisks2.Drive";

/// Parses `user-dirs.dirs` (`XDG_DOCUMENTS_DIR="$HOME/Documents"`) into
/// `DOCUMENTS -> path`. Only `$HOME/...` and absolute values are valid.
pub fn parse_user_dirs(text: &str, home: &Path) -> HashMap<String, PathBuf> {
    let mut dirs = HashMap::new();
    for line in text.lines() {
        let line = line.trim();
        if line.starts_with('#') {
            continue;
        }
        let Some((key, value)) = line.split_once('=') else { continue };
        let Some(name) = key.trim().strip_prefix("XDG_").and_then(|k| k.strip_suffix("_DIR")) else {
            continue;
        };
        let value = value.trim().trim_matches('"');
        let path = if let Some(rest) = value.strip_prefix("$HOME") {
            let rest = rest.trim_start_matches('/');
            if rest.is_empty() { home.to_path_buf() } else { home.join(rest) }
        } else if value.starts_with('/') {
            PathBuf::from(value)
        } else {
            continue;
        };
        dirs.insert(name.to_owned(), path);
    }
    dirs
}

fn user_dirs() -> HashMap<String, PathBuf> {
    let home = home();
    let text = std::fs::read_to_string(sys::config_home().join("user-dirs.dirs")).unwrap_or_default();
    let mut dirs = parse_user_dirs(&text, &home);
    for (key, name) in [
        ("DESKTOP", "Desktop"),
        ("DOCUMENTS", "Documents"),
        ("DOWNLOAD", "Downloads"),
        ("MUSIC", "Music"),
        ("PICTURES", "Pictures"),
        ("VIDEOS", "Videos"),
    ] {
        dirs.entry(key.to_owned()).or_insert_with(|| home.join(name));
    }
    dirs
}

fn place(name: &str, path: &str, icon: &str, kind: &str) -> Value {
    let (free, total) = if path.starts_with('/') { sys::space(Path::new(path)) } else { (0, 0) };
    json!({
        "name": name, "path": path, "icon": icon, "kind": kind, "device": "",
        "removable": false, "mounted": true, "canEject": false, "free": free, "total": total,
    })
}

fn display_name(path: &Path) -> String {
    path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_else(|| path.display().to_string())
}

/// The `places` reply.
pub fn places() -> Value {
    let home = home();
    let home_str = home.to_string_lossy().into_owned();
    let mut list =
        vec![place("Home", &home_str, "home", "home"), place("Recent", "recent:", "recent", "recent")];
    let dirs = user_dirs();
    let mut seen = vec![home.clone()];
    for (key, icon) in [
        ("DESKTOP", "desktop"),
        ("DOCUMENTS", "documents"),
        ("DOWNLOAD", "downloads"),
        ("MUSIC", "music"),
        ("PICTURES", "pictures"),
        ("SCREENSHOTS", "screenshots"),
        ("VIDEOS", "videos"),
    ] {
        let path = if key == "SCREENSHOTS" {
            dirs.get("PICTURES").map(|p| p.join("Screenshots"))
        } else {
            dirs.get(key).cloned()
        };
        let Some(path) = path.filter(|p| p.is_dir() && !seen.contains(p)) else { continue };
        let name = if key == "SCREENSHOTS" { "Screenshots".to_owned() } else { display_name(&path) };
        list.push(place(&name, &path.to_string_lossy(), icon, "user"));
        seen.push(path);
    }
    let drives = drives().unwrap_or_else(|e| {
        eprintln!("isla-files: udisks2: {e:#}");
        Vec::new()
    });
    let mounted: Vec<String> = drives
        .iter()
        .filter_map(|d| d["path"].as_str().filter(|p| !p.is_empty()).map(str::to_owned))
        .collect();
    list.extend(drives);
    list.extend(other_mounts(&mounted));
    let count = super::trash::count();
    let mut trash = place("Trash", "trash:", "trash", "trash");
    let (free, total) = sys::space(&super::trash::home_trash());
    trash["free"] = free.into();
    trash["total"] = total.into();
    list.push(trash);
    json!({ "places": list, "trashCount": count })
}

/// Mounts users care about that udisks2 does not report: network and FUSE
/// mounts and anything under the usual mount roots.
fn other_mounts(skip: &[String]) -> Vec<Value> {
    let mut out = Vec::new();
    for mount in sys::mounts() {
        let point = mount.point.to_string_lossy().into_owned();
        if skip.contains(&point) || out.iter().any(|p: &Value| p["path"] == point.as_str()) {
            continue;
        }
        if mount.fstype == "fuse.gvfsd-fuse" {
            // Each gvfs mount (sftp, smb, phones) is a folder of the gvfs root.
            if let Ok(dir) = std::fs::read_dir(&mount.point) {
                for entry in dir.flatten() {
                    let path = entry.path();
                    let mut p =
                        place(&gvfs_name(&display_name(&path)), &path.to_string_lossy(), "network", "mount");
                    p["device"] = path.to_string_lossy().into_owned().into();
                    out.push(p);
                }
            }
            continue;
        }
        let network =
            matches!(mount.fstype.as_str(), "fuse.sshfs" | "nfs" | "nfs4" | "cifs" | "smb3" | "fuse.rclone");
        let under_root = ["/run/media", "/media", "/mnt"].iter().any(|root| mount.point.starts_with(root));
        if !(network || under_root) || mount.point == Path::new("/mnt") || mount.point == Path::new("/media")
        {
            continue;
        }
        let icon = if network { "network" } else { "drive" };
        let mut p = place(&display_name(&mount.point), &point, icon, "mount");
        p["device"] = point.clone().into();
        out.push(p);
    }
    out
}

/// gvfs folder names (`sftp:host=box,user=u`) shortened to the host.
fn gvfs_name(raw: &str) -> String {
    raw.split(',')
        .flat_map(|part| part.split(':'))
        .find_map(|part| part.strip_prefix("host=").or_else(|| part.strip_prefix("server=")))
        .map(str::to_owned)
        .unwrap_or_else(|| raw.to_owned())
}

type Props = HashMap<String, OwnedValue>;
type Objects = HashMap<OwnedObjectPath, HashMap<String, Props>>;

fn system_bus() -> Result<Connection> {
    Connection::system().context("no system bus")
}

fn managed_objects(conn: &Connection) -> Result<Objects> {
    let proxy = Proxy::new(conn, UDISKS, UDISKS_ROOT, "org.freedesktop.DBus.ObjectManager")?;
    Ok(proxy.call("GetManagedObjects", &())?)
}

fn prop<T: TryFrom<OwnedValue>>(props: &Props, key: &str) -> Option<T> {
    props.get(key).and_then(|v| v.try_clone().ok()).and_then(|v| T::try_from(v).ok())
}

/// A `ay` property holding a NUL-terminated path.
fn bytes_path(bytes: Vec<u8>) -> String {
    let end = bytes.iter().position(|b| *b == 0).unwrap_or(bytes.len());
    String::from_utf8_lossy(&bytes[..end]).into_owned()
}

fn mount_points(fs: &Props) -> Vec<String> {
    prop::<Vec<Vec<u8>>>(fs, "MountPoints").unwrap_or_default().into_iter().map(bytes_path).collect()
}

fn human_size(bytes: u64) -> String {
    const UNITS: &[&str] = &["B", "kB", "MB", "GB", "TB"];
    let mut value = bytes as f64;
    let mut unit = 0;
    while value >= 1000.0 && unit + 1 < UNITS.len() {
        value /= 1000.0;
        unit += 1;
    }
    if value >= 10.0 || unit == 0 {
        format!("{value:.0} {}", UNITS[unit])
    } else {
        format!("{value:.1} {}", UNITS[unit])
    }
}

/// Removable drives (and non-system internal ones) with a file system.
fn drives() -> Result<Vec<Value>> {
    let conn = system_bus()?;
    let objects = managed_objects(&conn)?;
    let mut out = Vec::new();
    for (path, ifaces) in &objects {
        let (Some(block), Some(fs)) = (ifaces.get(BLOCK), ifaces.get(FILESYSTEM)) else { continue };
        if prop::<bool>(block, "HintIgnore").unwrap_or(false) {
            continue;
        }
        let drive_path: Option<OwnedObjectPath> = prop(block, "Drive");
        let drive = drive_path.as_ref().and_then(|d| objects.get(d)).and_then(|i| i.get(DRIVE));
        let removable = drive.is_some_and(|d| {
            prop::<bool>(d, "Removable").unwrap_or(false)
                || prop::<bool>(d, "MediaRemovable").unwrap_or(false)
        });
        let system = prop::<bool>(block, "HintSystem").unwrap_or(true);
        if !removable && system {
            continue;
        }
        let points = mount_points(fs);
        let mounted = points.first().cloned().unwrap_or_default();
        let size = prop::<u64>(block, "Size").unwrap_or(0);
        let label = prop::<String>(block, "IdLabel").filter(|l| !l.trim().is_empty());
        let hint = prop::<String>(block, "HintName").filter(|l| !l.trim().is_empty());
        let name = label.or(hint).unwrap_or_else(|| {
            let model = drive
                .map(|d| {
                    let vendor = prop::<String>(d, "Vendor").unwrap_or_default();
                    let model = prop::<String>(d, "Model").unwrap_or_default();
                    format!("{} {}", vendor.trim(), model.trim()).trim().to_owned()
                })
                .unwrap_or_default();
            let size = human_size(size);
            if model.is_empty() { format!("{size} Volume") } else { format!("{model} {size}") }
        });
        let usb = drive.and_then(|d| prop::<String>(d, "ConnectionBus")).is_some_and(|bus| bus == "usb");
        let can_eject = drive.is_some_and(|d| {
            prop::<bool>(d, "Ejectable").unwrap_or(false) || prop::<bool>(d, "CanPowerOff").unwrap_or(false)
        });
        let (free, total) = if mounted.is_empty() { (0, size) } else { sys::space(Path::new(&mounted)) };
        out.push(json!({
            "name": name,
            "path": mounted,
            "icon": if usb { "usb" } else { "drive" },
            "kind": "drive",
            "device": path.as_str(),
            "removable": removable,
            "mounted": !mounted.is_empty(),
            "canEject": can_eject,
            "free": free,
            "total": total,
        }));
    }
    // GetManagedObjects is a map: keep the sidebar stable.
    out.sort_by(|a, b| a["device"].as_str().cmp(&b["device"].as_str()));
    Ok(out)
}

fn no_options() -> HashMap<&'static str, zbus::zvariant::Value<'static>> {
    HashMap::new()
}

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

/// udisks2 errors carry a long D-Bus name; the message is what users read.
fn dbus_err(error: zbus::Error) -> anyhow::Error {
    match error {
        zbus::Error::MethodError(_, Some(message), _) => anyhow!("{message}"),
        other => anyhow!("{other}"),
    }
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
    for (path, ifaces) in managed_objects(&conn)? {
        let (Some(block), Some(fs)) = (ifaces.get(BLOCK), ifaces.get(FILESYSTEM)) else { continue };
        let on_drive = prop::<OwnedObjectPath>(block, "Drive").is_some_and(|d| d == drive);
        if on_drive && !mount_points(fs).is_empty() {
            unmount_block(&conn, path.as_str())?;
        }
    }
    let drive_proxy = Proxy::new(&conn, UDISKS, drive.as_str(), DRIVE)?;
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

/// Watches udisks2 for drives and file systems coming and going (its own
/// thread, blocking on the system bus).
pub fn watch_udisks() {
    let result = (|| -> Result<()> {
        let conn = system_bus()?;
        let manager = Proxy::new(&conn, UDISKS, UDISKS_ROOT, "org.freedesktop.DBus.ObjectManager")?;
        for _signal in manager.receive_all_signals()? {
            super::watch::places_changed();
        }
        Ok(())
    })();
    if let Err(error) = result {
        eprintln!("isla-files: not watching udisks2: {error:#}");
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn user_dirs_file() {
        let text = "# comment\nXDG_DESKTOP_DIR=\"$HOME/Desktop\"\nXDG_DOWNLOAD_DIR=\"$HOME/Stuff/Downloads\"\n\
                    XDG_TEMPLATES_DIR=\"$HOME/\"\nXDG_MUSIC_DIR=\"/data/music\"\nXDG_BAD_DIR=\"relative\"\n";
        let dirs = parse_user_dirs(text, Path::new("/home/u"));
        assert_eq!(dirs["DESKTOP"], PathBuf::from("/home/u/Desktop"));
        assert_eq!(dirs["DOWNLOAD"], PathBuf::from("/home/u/Stuff/Downloads"));
        assert_eq!(dirs["TEMPLATES"], PathBuf::from("/home/u"));
        assert_eq!(dirs["MUSIC"], PathBuf::from("/data/music"));
        assert!(!dirs.contains_key("BAD"));
    }

    #[test]
    fn names() {
        assert_eq!(human_size(15_931_539_456), "16 GB");
        assert_eq!(human_size(1_500_000_000), "1.5 GB");
        assert_eq!(gvfs_name("sftp:host=box.local,user=u"), "box.local");
    }
}
