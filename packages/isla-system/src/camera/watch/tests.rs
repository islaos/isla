//! The watch on a scratch directory: which nodes count, events, and a
//! replugged camera.

use super::{Watch, is_video};

#[test]
fn only_numbered_video_nodes_count() {
    assert!(is_video(b"video0"));
    assert!(is_video(b"video12"));
    assert!(!is_video(b"video"));
    assert!(!is_video(b"video-left"));
    assert!(!is_video(b"vbi0"));
    assert!(!is_video(b"media0"));
}

fn scratch(name: &str) -> std::path::PathBuf {
    let dir = std::env::temp_dir().join(format!("isla-system-{name}-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    dir
}

#[test]
fn an_open_wakes_it_and_a_new_device_is_watched() {
    let dir = scratch("watch");
    std::fs::write(dir.join("video0"), b"").unwrap();
    std::fs::write(dir.join("null"), b"").unwrap();
    let mut watch = Watch::new(&dir).unwrap();
    assert_eq!(watch.devices(), vec![dir.join("video0")]);
    drop(std::fs::File::open(dir.join("null")).unwrap());
    drop(std::fs::File::open(dir.join("video0")).unwrap());
    assert!(watch.read_events().unwrap(), "opening video0 is an event, null is not");
    std::fs::write(dir.join("video1"), b"").unwrap();
    watch.wait().unwrap();
    assert_eq!(watch.devices(), vec![dir.join("video0"), dir.join("video1")]);
    std::fs::remove_file(dir.join("video0")).unwrap();
    watch.wait().unwrap();
    assert_eq!(watch.devices(), vec![dir.join("video1")]);
    std::fs::remove_dir_all(&dir).unwrap();
}

#[test]
fn a_camera_replugged_while_held_is_watched_again() {
    let dir = scratch("replug");
    std::fs::write(dir.join("video0"), b"").unwrap();
    let mut watch = Watch::new(&dir).unwrap();
    // An app still holds the old node while the camera is unplugged
    // and comes back as the same name, a new inode.
    let held = std::fs::File::open(dir.join("video0")).unwrap();
    watch.wait().unwrap();
    std::fs::remove_file(dir.join("video0")).unwrap();
    std::fs::write(dir.join("video0"), b"").unwrap();
    watch.wait().unwrap();
    drop(held);
    watch.wait().unwrap();
    assert_eq!(watch.devices(), vec![dir.join("video0")]);
    drop(std::fs::File::open(dir.join("video0")).unwrap());
    assert!(watch.read_events().unwrap(), "the new node's open is seen");
    std::fs::remove_dir_all(&dir).unwrap();
}
