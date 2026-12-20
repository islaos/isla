//! A game's exes: found, ordered, helpers and links left out.

use std::os::unix::fs::symlink;

use super::{Tree, chmod};
use crate::games::exes;

/// An ELF header's start, padded to `size` bytes.
fn elf(size: usize) -> Vec<u8> {
    let mut bytes = b"\x7fELF\x02\x01\x01".to_vec();
    bytes.resize(size, 0);
    bytes
}

#[test]
fn exes_are_ordered_and_helpers_left_out() {
    let tree = Tree::new("exes");
    tree.write("Game.exe", &[0; 100]);
    std::fs::create_dir_all(tree.path("Game_Data")).unwrap();
    tree.write("Huge.exe", &[0; 5000]);
    tree.write("bin/Tool.EXE", &[0; 9000]);
    tree.write("bin/x64/Deep.exe", &[0; 50]);
    tree.write("bin/x64/too/Deeper.exe", &[0; 99999]);
    tree.write("UnityCrashHandler64.exe", &[0; 10]);
    tree.write("unins000.exe", &[0; 10]);
    tree.write("vc_redist.x64.exe", &[0; 10]);
    tree.write("_CommonRedist/setup.exe", &[0; 10]);
    tree.write("Redist/other.exe", &[0; 10]);
    tree.write("crashpad_handler.exe", &[0; 10]);
    chmod(&tree.write("game.x86_64", &elf(3000)), 0o755);
    chmod(&tree.write("libfoo.so", &elf(4000)), 0o755);
    chmod(&tree.write("libbar.so.1", &elf(4000)), 0o755);
    tree.write("notexec", &elf(4000));
    chmod(&tree.write("script.sh", b"#!/bin/sh\n"), 0o755);
    symlink(tree.path("Huge.exe"), tree.path("Link.exe")).unwrap();
    symlink(tree.path("bin"), tree.path("linkdir")).unwrap();
    let found: Vec<(String, bool)> = exes::find(&tree.0).into_iter().map(|e| (e.exe, e.wine)).collect();
    let expected = [("Game", true), ("Huge", true), ("game.x86_64", false), ("Tool", true), ("Deep", true)];
    let expected: Vec<(String, bool)> = expected.iter().map(|(e, w)| (e.to_string(), *w)).collect();
    assert_eq!(found, expected);
}

#[test]
fn at_most_eight_exes() {
    let tree = Tree::new("eight");
    for k in 0..12 {
        tree.write(&format!("e{k:02}.exe"), &vec![0; 100 + k]);
    }
    let found = exes::find(&tree.0);
    assert_eq!(found.len(), 8);
    assert_eq!(found[0].exe, "e11");
}
