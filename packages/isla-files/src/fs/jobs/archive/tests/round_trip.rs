//! Compress then extract: every format keeps the tree, smart and folder
//! modes place results right, unicode names survive.

use super::{Format, Policy, assert_same, extract, mkdir, pack, staging_left, sync, tree, unpack_to};

#[test]
fn round_trips() {
    for format in [Format::Zip, Format::TarGz, Format::TarXz, Format::TarZst, Format::TarBz2] {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        let src = tree(r);
        let archive = pack(std::slice::from_ref(&src), r, None, format);
        assert_eq!(archive, r.join(format!("src{}", format.ext())));
        let out = unpack_to(&archive, &mkdir(r.join("x")), false, Policy::Ask);
        assert_eq!(out.state, "done", "{format:?}: {}", out.error);
        assert_eq!(out.results, vec![r.join("x/src").to_string_lossy()]);
        assert_same(&src, &r.join("x/src"));
        assert!(staging_left(&r.join("x")).is_empty());
        assert!(staging_left(r).is_empty());
    }
}

#[test]
fn seven_zip_reads() {
    // libarchive's 7z writer keeps contents and folders; modes and links
    // are not compared.
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let src = tree(r);
    std::fs::remove_file(src.join("link")).unwrap();
    let archive = pack(&[src], r, Some("seven"), Format::SevenZip);
    let out = unpack_to(&archive, &mkdir(r.join("x")), false, Policy::Ask);
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(std::fs::read_to_string(r.join("x/src/a.txt")).unwrap(), "aaa");
    assert_eq!(std::fs::read_to_string(r.join("x/src/sub/b.txt")).unwrap(), "bb".repeat(5000));
    assert!(r.join("x/src/empty").is_dir());
}

#[test]
fn bare_gzip_file() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    std::fs::write(r.join("notes.txt"), "hello").unwrap();
    let archive = pack(&[r.join("notes.txt")], r, Some("notes.txt"), Format::RawGz);
    assert_eq!(archive, r.join("notes.txt.gz"));
    let out = unpack_to(&archive, &mkdir(r.join("x")), false, Policy::Ask);
    assert_eq!(out.state, "done", "{}", out.error);
    assert_eq!(out.results, vec![r.join("x/notes.txt").to_string_lossy()]);
    assert_eq!(std::fs::read_to_string(r.join("x/notes.txt")).unwrap(), "hello");
}

#[test]
fn smart_and_folder_modes() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let src = tree(r);
    let single = pack(std::slice::from_ref(&src), r, Some("pack"), Format::Zip);
    let multi = pack(&[src.join("a.txt"), src.join("sub")], r, None, Format::TarGz);
    assert_eq!(multi, r.join("Archive.tar.gz"));
    let x = mkdir(r.join("x"));

    let out = unpack_to(&single, &x, false, Policy::Ask);
    assert_eq!(out.results, vec![x.join("src").to_string_lossy()]);
    let out = unpack_to(&single, &x, true, Policy::Ask);
    assert_eq!(out.results, vec![x.join("pack").to_string_lossy()]);
    assert!(x.join("pack/src/sub/b.txt").exists());
    let out = unpack_to(&multi, &x, false, Policy::Ask);
    assert_eq!(out.results, vec![x.join("Archive").to_string_lossy()]);
    assert_eq!(std::fs::read_to_string(x.join("Archive/a.txt")).unwrap(), "aaa");
    assert!(x.join("Archive/sub/b.txt").exists());
    assert!(staging_left(&x).is_empty());

    // Without `dest`, next to the archive.
    let out = sync("extract", Policy::Ask, |run| extract(run, std::slice::from_ref(&multi), None, false));
    assert_eq!(out.results, vec![r.join("Archive").to_string_lossy()]);
}

#[test]
fn unicode_names_survive() {
    let root = tempfile::tempdir().unwrap();
    let r = root.path();
    let dir = mkdir(r.join("Fotos de verão"));
    std::fs::write(dir.join("café ☕.txt"), "x").unwrap();
    for format in [Format::Zip, Format::TarGz] {
        let archive = pack(std::slice::from_ref(&dir), r, None, format);
        let x = mkdir(r.join(format!("x{}", format.ext())));
        let out = unpack_to(&archive, &x, false, Policy::Ask);
        assert_eq!(out.state, "done", "{}", out.error);
        assert!(x.join("Fotos de verão/café ☕.txt").exists(), "{format:?}");
    }
}
