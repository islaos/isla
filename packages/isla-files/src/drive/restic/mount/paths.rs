// Mount paths and the fusermount3 calls, and the command handler.

use super::*;

/// Holds the mounts `paths` are under, for a job reading from them.
pub fn hold(paths: &[PathBuf]) -> Vec<Hold> {
    let root = root();
    let remotes: BTreeSet<&str> = paths
        .iter()
        .filter_map(|path| path.strip_prefix(&root).ok()?.components().next()?.as_os_str().to_str())
        .collect();
    remotes.into_iter().map(|remote| GLOBAL.hold(remote, Instant::now())).collect()
}

/// Where the mounts live: `$XDG_RUNTIME_DIR/isla/packed`.
pub fn root() -> PathBuf {
    let runtime = std::env::var_os("XDG_RUNTIME_DIR").map(PathBuf::from).filter(|dir| dir.is_absolute());
    runtime
        .unwrap_or_else(|| PathBuf::from(format!("/run/user/{}", crate::fs::sys::uid())))
        .join("isla/packed")
}

/// Whether `path` is under the mounts (`thumbs` refuses it).
pub fn is_packed(path: &str) -> bool {
    Path::new(path).starts_with(root())
}

/// Whether a file system is mounted at `path` (a dead FUSE mount answers
/// ENOTCONN).
pub fn mounted(path: &Path) -> bool {
    match std::fs::metadata(path) {
        Err(e) => e.raw_os_error() == Some(libc::ENOTCONN),
        Ok(meta) => {
            let parent = path.parent().and_then(|parent| std::fs::metadata(parent).ok());
            parent.is_some_and(|parent| parent.dev() != meta.dev())
        }
    }
}

pub(super) fn fusermount(args: &[&str], path: &Path) -> Command {
    let mut cmd = Command::new("fusermount3");
    cmd.args(args)
        .arg(path)
        .env("PATH", super::super::wrapped_path())
        .stdin(Stdio::null())
        .stdout(Stdio::null());
    cmd
}

/// Lazily unmounts `path` when something is mounted there.
pub fn unmount(path: &Path) {
    if mounted(path) {
        let _ = fusermount(&["-u", "-z"], path).stderr(Stdio::null()).status();
    }
}

/// Unmounts `path` unless a file in it is open; false when it is
/// (`fusermount3 -u` answered busy) and the mount stays.
pub fn unmount_unless_busy(path: &Path) -> bool {
    match fusermount(&["-u"], path).stderr(Stdio::piped()).output() {
        Ok(out) => out.status.success() || !says_busy(&String::from_utf8_lossy(&out.stderr)),
        Err(_) => true,
    }
}

/// Whether fusermount3's stderr says EBUSY.
pub fn says_busy(stderr: &str) -> bool {
    stderr.contains("Device or resource busy")
}

/// The mount point, unmounted and made (0700, as its parents Isla makes).
pub fn prepare(path: &Path) -> Result<()> {
    unmount(path);
    std::fs::DirBuilder::new().recursive(true).mode(0o700).create(path)?;
    Ok(())
}

pub(super) static GLOBAL: LazyLock<Arc<Mounts>> = LazyLock::new(|| {
    let fake = std::env::var_os("ISLA_RESTIC_MOUNT_FAKE").is_some_and(|v| v == "1");
    let start: Box<Start> = if fake { Box::new(fake::start) } else { Box::new(serve::start) };
    let mounts = Arc::new(Mounts::new(root(), IDLE, start));
    let reaper = Arc::clone(&mounts);
    std::thread::spawn(move || {
        loop {
            std::thread::sleep(REAP_EVERY);
            reaper.reap(Instant::now());
        }
    });
    mounts
});

/// Unmounts what an earlier core left under the mounts (the core's start).
pub fn start() {
    std::thread::spawn(|| {
        let Ok(dir) = std::fs::read_dir(root()) else { return };
        dir.flatten().for_each(|entry| unmount(&entry.path()));
    });
}

/// Serves `drivePackedMount`; `Err(req)` for any other.
pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "drivePackedMount" => req.spawn(|r| {
            let remote = r.str("remote")?;
            if !valid_remote(&remote) || !super::super::super::remote::accounts().contains(&remote) {
                bail!("not an account: {remote}");
            }
            let path = GLOBAL.mount(&remote, Instant::now())?;
            Ok(json!({ "path": path }))
        }),
        _ => return Err(req),
    }
    Ok(())
}
