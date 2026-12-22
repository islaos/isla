//! Places for mounts udisks2 does not report, read from mountinfo:
//! network, FUSE and gvfs mounts and anything under the mount roots.

use std::path::Path;

use serde_json::Value;

use super::{display_name, place};
use crate::fs::sys;

/// Mounts users care about that udisks2 does not report: network and FUSE
/// mounts and anything under the usual mount roots.
pub(super) fn other_mounts(skip: &[String]) -> Vec<Value> {
    let mut out = Vec::new();
    // With an invented disk the host's mounts stay out too.
    if sys::fake_space().is_some() {
        return out;
    }
    for mount in sys::mounts() {
        let point = mount.point.to_string_lossy().into_owned();
        if skip.contains(&point) || out.iter().any(|p: &Value| p["path"] == point.as_str()) {
            continue;
        }
        if mount.fstype == "fuse.gvfsd-fuse" {
            gvfs_places(&mount.point, &mut out);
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

/// Each gvfs mount (sftp, smb, phones) is a folder of the gvfs root.
fn gvfs_places(root: &Path, out: &mut Vec<Value>) {
    if let Ok(dir) = std::fs::read_dir(root) {
        for entry in dir.flatten() {
            let path = entry.path();
            let mut p = place(&gvfs_name(&display_name(&path)), &path.to_string_lossy(), "network", "mount");
            p["device"] = path.to_string_lossy().into_owned().into();
            out.push(p);
        }
    }
}

/// gvfs folder names (`sftp:host=box,user=u`) shortened to the host.
fn gvfs_name(raw: &str) -> String {
    raw.split(',')
        .flat_map(|part| part.split(':'))
        .find_map(|part| part.strip_prefix("host=").or_else(|| part.strip_prefix("server=")))
        .map(str::to_owned)
        .unwrap_or_else(|| raw.to_owned())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn gvfs_names() {
        assert_eq!(gvfs_name("sftp:host=box.local,user=u"), "box.local");
    }
}
