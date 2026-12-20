// Tests of the workshop watcher rounds.

use super::round::{Round, Woke, merge};
use super::{Watcher, pipe, stopped};
use crate::workshop::library::targets::{Target, Targets};
use std::collections::HashMap;
use std::time::Duration;

fn set(dir: &std::path::Path, only: &[&str]) -> Targets {
    let only = only.iter().map(|n| n.to_string()).collect();
    Targets { dirs: vec![Target { dir: dir.to_path_buf(), only }], mounts: false, states: Vec::new() }
}

#[test]
fn one_folder_twice_counts_the_names_of_both() {
    let names = |n: &[&str]| n.iter().map(|s| s.to_string()).collect::<Vec<_>>();
    let mut only = HashMap::new();
    merge(&mut only, 1, names(&["libraryfolders.vdf"]));
    merge(&mut only, 1, names(&["workshop", "libraryfolders.vdf"]));
    assert_eq!(only[&1], names(&["libraryfolders.vdf", "workshop"]), "union, once each");
    merge(&mut only, 1, Vec::new());
    assert!(only[&1].is_empty(), "any name wins");
    merge(&mut only, 1, names(&["workshop"]));
    assert!(only[&1].is_empty(), "still any name");
    merge(&mut only, 2, Vec::new());
    merge(&mut only, 2, names(&["workshop"]));
    assert!(only[&2].is_empty(), "any name first, then a name");
}

#[test]
fn only_the_names_that_count_wake_it_and_stop_ends_it() {
    let dir = std::env::temp_dir().join(format!("isla-workshop-watch-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&dir);
    std::fs::create_dir_all(&dir).unwrap();
    let (stop_read, stop_write) = pipe().unwrap();
    let mut round = Round::new(set(&dir, &["libraryfolders.vdf", "workshop"])).unwrap();
    let short = Some(Duration::from_millis(50));
    let quiet = |round: &mut Round| round.wait(&stop_read, short).unwrap();
    assert_eq!(quiet(&mut round), Woke::Timeout, "nothing happened");
    std::fs::write(dir.join("appmanifest_730.acf"), b"x").unwrap();
    assert_eq!(quiet(&mut round), Woke::Change { files: false, mounts: false }, "another game's manifest");
    std::fs::create_dir(dir.join("workshop")).unwrap();
    assert_eq!(quiet(&mut round), Woke::Change { files: true, mounts: false }, "the workshop folder");
    assert_eq!(quiet(&mut round), Woke::Timeout, "read off: quiet again");
    std::fs::write(dir.join("libraryfolders.vdf"), b"x").unwrap();
    assert_eq!(quiet(&mut round), Woke::Change { files: true, mounts: false }, "the vdf");
    Watcher { stop: stop_write }.stop();
    assert_eq!(round.wait(&stop_read, None).unwrap(), Woke::Stop, "told to stop");
    assert!(stopped(&stop_read));
    std::fs::remove_dir_all(&dir).unwrap();
}
