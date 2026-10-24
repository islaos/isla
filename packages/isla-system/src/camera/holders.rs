//! Who holds a camera device open: `/proc/<pid>/fd` links that name one,
//! the way `fuser` finds them. Only the user's own processes can be read,
//! which are the apps that matter; PipeWire and WirePlumber are left out
//! (an app reading a camera through them shows as their PipeWire client).

use std::path::{Path, PathBuf};

use serde_json::{Value, json};

use crate::sampler::procs::clean_name;

/// PipeWire's daemons open the camera for their clients, which the island
/// sees as PipeWire streams with the app's name.
const IGNORED: [&str; 3] = ["pipewire", "wireplumber", "pipewire-media-session"];
/// How far up a process's parents are followed to find the island.
const DEPTH: usize = 32;

/// The helper itself, left out, and the island that started it: a holder
/// below the island is one of its web apps (QtWebEngine's processes).
pub struct Me {
    pub pid: u32,
    pub island: u32,
}

/// `[{pid, name, own}]` of the processes holding any of `devices` open, by
/// pid, the helper left out. `name` is the process's cleaned `comm` (bytes
/// that are not UTF-8 replaced, never dropped), `own` whether the island
/// is among its parents. Nothing else about a process leaves here.
pub fn scan(proc: &Path, devices: &[PathBuf], me: &Me) -> Vec<Value> {
    if devices.is_empty() {
        return Vec::new();
    }
    let Ok(entries) = std::fs::read_dir(proc) else { return Vec::new() };
    let mut pids: Vec<u32> = entries
        .flatten()
        .filter_map(|e| e.file_name().to_str().and_then(|s| s.parse().ok()))
        .filter(|&pid| pid != me.pid)
        .collect();
    pids.sort_unstable();
    let mut out = Vec::new();
    for pid in pids {
        let dir = proc.join(pid.to_string());
        if !holds(&dir.join("fd"), devices) {
            continue;
        }
        let Ok(comm) = std::fs::read(dir.join("comm")) else { continue };
        let comm = String::from_utf8_lossy(&comm);
        let name = clean_name(comm.trim_end_matches('\n'));
        if !IGNORED.contains(&name) {
            out.push(json!({ "pid": pid, "name": name, "own": below(proc, pid, me.island) }));
        }
    }
    out
}

/// Some descriptor in `fd_dir` links to one of `devices`. Another user's
/// process (or one that just left) cannot be read and holds nothing here.
fn holds(fd_dir: &Path, devices: &[PathBuf]) -> bool {
    let Ok(fds) = std::fs::read_dir(fd_dir) else { return false };
    fds.flatten().any(|fd| std::fs::read_link(fd.path()).is_ok_and(|target| devices.contains(&target)))
}

/// `pid` is `ancestor` or one of its descendants.
fn below(proc: &Path, mut pid: u32, ancestor: u32) -> bool {
    for _ in 0..DEPTH {
        if pid == ancestor {
            return true;
        }
        match parent(proc, pid) {
            Some(p) if p > 1 => pid = p,
            _ => return false,
        }
    }
    false
}

/// The `ppid` of `/proc/<pid>/stat`: the second field after `comm`, which
/// ends at the last `)`.
fn parent(proc: &Path, pid: u32) -> Option<u32> {
    let stat = std::fs::read(proc.join(pid.to_string()).join("stat")).ok()?;
    let stat = String::from_utf8_lossy(&stat);
    stat[stat.rfind(')')? + 1..].split_whitespace().nth(1)?.parse().ok()
}

#[cfg(test)]
mod tests {
    use std::os::unix::fs::symlink;
    use std::path::{Path, PathBuf};

    use serde_json::json;

    use super::{Me, scan};

    fn process(root: &Path, pid: u32, ppid: u32, comm: &[u8], links: &[&str]) {
        let dir = root.join(pid.to_string());
        let fd = dir.join("fd");
        std::fs::create_dir_all(&fd).unwrap();
        let mut line = comm.to_vec();
        line.push(b'\n');
        std::fs::write(dir.join("comm"), line).unwrap();
        std::fs::write(dir.join("stat"), format!("{pid} (x) y) S {ppid} 1 1 0 -1")).unwrap();
        for (i, target) in links.iter().enumerate() {
            symlink(target, fd.join(i.to_string())).unwrap();
        }
    }

    #[test]
    fn holders_are_the_apps_with_a_device_open() {
        let root = std::env::temp_dir().join(format!("isla-system-proc-{}", std::process::id()));
        let _ = std::fs::remove_dir_all(&root);
        process(&root, 40, 1, b"chrome", &["/dev/null", "/dev/video0"]);
        process(&root, 41, 1, b".zoom-wrapped", &["/dev/video2"]);
        process(&root, 42, 1, b"pipewire", &["/dev/video0"]);
        process(&root, 43, 1, b"firefox", &["/dev/video1", "socket:[12]"]);
        process(&root, 44, 30, b"isla-system", &["/dev/video0"]);
        // The island (30), its QtWebEngine zygote (31) and a renderer.
        process(&root, 30, 1, b"quickshell", &[]);
        process(&root, 31, 30, b"QtWebEngineProc", &[]);
        process(&root, 45, 31, b"QtWebEngineProc", &["/dev/video0"]);
        // The kernel cut a two-byte character in half.
        process(&root, 46, 1, b"c\xc3", &["/dev/video2"]);
        std::fs::create_dir_all(root.join("self")).unwrap();
        let devices: Vec<PathBuf> = ["/dev/video0", "/dev/video2"].iter().map(PathBuf::from).collect();
        let found = scan(&root, &devices, &Me { pid: 44, island: 30 });
        std::fs::remove_dir_all(&root).unwrap();
        assert_eq!(
            found,
            vec![
                json!({ "pid": 40, "name": "chrome", "own": false }),
                json!({ "pid": 41, "name": "zoom", "own": false }),
                json!({ "pid": 45, "name": "QtWebEngineProc", "own": true }),
                json!({ "pid": 46, "name": "c\u{fffd}", "own": false }),
            ]
        );
    }

    #[test]
    fn no_devices_scans_nothing() {
        assert!(scan(Path::new("/proc"), &[], &Me { pid: 0, island: 0 }).is_empty());
    }
}
