// Tests of busy and held mounts and the sandbox stand-in.

use super::*;

#[test]
fn keeps_a_busy_or_held_mount() {
    let b = bench();
    let t0 = Instant::now();
    let minutes = |m: u64| t0 + Duration::from_secs(m * 60);
    b.mounts.mount("gdrive-pessoal", t0).unwrap();
    // A player has a file open: the unmount answers busy, the mount stays
    // and counts as used then.
    b.busy.store(true, Ordering::SeqCst);
    b.mounts.reap(minutes(11));
    assert_eq!(b.stops.load(Ordering::SeqCst), 0);
    b.busy.store(false, Ordering::SeqCst);
    b.mounts.reap(minutes(20));
    assert_eq!(b.stops.load(Ordering::SeqCst), 0);
    b.mounts.reap(minutes(21));
    assert_eq!(b.stops.load(Ordering::SeqCst), 1);
    // A copy out of it holds it however long it runs; its idle time
    // starts when the copy ends.
    b.mounts.mount("gdrive-pessoal", minutes(30)).unwrap();
    let hold = b.mounts.hold("gdrive-pessoal", minutes(30));
    b.mounts.reap(minutes(90));
    assert_eq!(b.stops.load(Ordering::SeqCst), 1);
    drop(hold);
    b.mounts.reap(Instant::now() + Duration::from_secs(9 * 60));
    assert_eq!(b.stops.load(Ordering::SeqCst), 1);
    b.mounts.reap(Instant::now() + Duration::from_secs(11 * 60));
    assert_eq!((b.starts.load(Ordering::SeqCst), b.stops.load(Ordering::SeqCst)), (2, 2));
    // What fusermount3 says for EBUSY, and for a folder not mounted.
    assert!(says_busy(
        "fusermount3: failed to unmount /run/user/1000/isla/packed/g: Device or resource busy\n"
    ));
    assert!(!says_busy("fusermount3: entry for /tmp/x not found in /etc/mtab\n"));
}

#[test]
fn tolerates_only_ownership_errors_in_the_namespace() {
    // What restic 0.19 says restoring in the sandbox's user namespace.
    let chown = "ignoring error for /tmp: lchown /tmp/x/tmp: invalid argument\nFatal: There were 1 errors\n";
    assert!(fake::only_ownership(chown));
    let other = format!("{chown}ignoring error for /tmp/a: open /tmp/x/tmp/a: no space left on device\n");
    assert!(!fake::only_ownership(&other));
    assert!(!fake::only_ownership("Fatal: wrong password or no key found\n"));
    assert!(!fake::only_ownership(&format!("{chown}Fatal: unable to open repository\n")));
    assert!(!fake::only_ownership(""));
}

#[test]
fn restores_each_tag_for_the_sandbox() {
    let dir = tempfile::tempdir().unwrap();
    let restic = super::super::super::local(dir.path());
    let source = dir.path().join("Videos");
    std::fs::create_dir(&source).unwrap();
    std::fs::write(source.join("frame.png"), "frame").unwrap();
    restic.ensure().unwrap();
    let source = source.to_str().unwrap();
    restic.output(&["backup", source, "--tag", "isla-k3f9", "--host", "desk", "--json"]).unwrap();
    let listed = restic.output(&["snapshots", "--json"]).unwrap();
    assert_eq!(fake::tags(&listed).into_iter().collect::<Vec<_>>(), ["isla-k3f9"]);
    let mount = dir.path().join("packed/gdrive-pessoal");
    let mut served = fake::restore(&restic, &mount).unwrap();
    assert!(served.alive());
    let latest = mount.join("tags/isla-k3f9/latest").join(source.trim_start_matches('/')).join("frame.png");
    assert_eq!(std::fs::read_to_string(latest).unwrap(), "frame");
    assert!(mount.join("snapshots").is_dir() && mount.join("ids").is_dir());
    served.stop();
    assert!(!served.alive() && mount.is_dir());
    assert_eq!(std::fs::read_dir(&mount).unwrap().count(), 0);
}
