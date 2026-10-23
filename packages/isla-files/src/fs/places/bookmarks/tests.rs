//! Tests for the GTK bookmarks: parsing, the sidebar places, exact edits.

use super::*;

fn names(places: &[Value]) -> Vec<&str> {
    places.iter().map(|p| p["name"].as_str().unwrap()).collect()
}

#[test]
fn parses_lines() {
    let odd = Path::new("/tmp/a b/ação #1%");
    let uri = crate::thumbs::uri_for(odd);
    assert_eq!(parse_line(&format!("{uri}\n")), Some(Bookmark { path: odd.to_path_buf(), label: None }));
    let labelled = parse_line("file:///srv/work My Work Folder\r\n").unwrap();
    assert_eq!(labelled.path, PathBuf::from("/srv/work"));
    assert_eq!(labelled.label.as_deref(), Some("My Work Folder"));
    assert_eq!(parse_line("file://localhost/srv").unwrap().path, PathBuf::from("/srv"));
    // Normalised, so it compares and is sent like any other path.
    let slashed = parse_line("file:///srv//x/./y/ Y").unwrap().path;
    assert_eq!(slashed.to_str(), Some("/srv/x/y"));
    assert!(with_bookmark(b"file:///srv/x/\n", Path::new("/srv/x")).is_none());
    for bad in ["", "\n", "sftp://host/srv Server", "file://otherhost/srv", "file:relative", "garbage"] {
        assert_eq!(parse_line(bad), None, "{bad:?}");
    }
}

#[test]
fn places_in_order_without_duplicates() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path();
    for name in ["Projects", "Documents", "with space", "Other"] {
        std::fs::create_dir(root.join(name)).unwrap();
    }
    let uri = |name: &str| crate::thumbs::uri_for(&root.join(name));
    let text = format!(
        "{}\nhttps://example.com/ Web\n\n{} Docs\n{}\n{} Spaced Label\n{}\n{}\nnot a bookmark\n{}",
        uri("Projects"),
        uri("Documents"),
        uri("Missing"),
        uri("with space"),
        uri("Projects"),
        crate::thumbs::uri_for(root),
        uri("Other"),
    );
    let seen = vec![root.to_path_buf(), root.join("Documents")];
    let places = bookmark_places(text.as_bytes(), seen);
    assert_eq!(names(&places), ["Projects", "Spaced Label", "Other"]);
    assert_eq!(places[0]["path"], root.join("Projects").to_string_lossy().as_ref());
    assert_eq!(places[0]["kind"], "bookmark");
    assert_eq!(places[0]["icon"], "folder");
    assert!(bookmark_places(b"", Vec::new()).is_empty());
}

#[test]
fn adds_like_gtk() {
    let path = Path::new("/srv/my work");
    let added = with_bookmark(b"file:///a A", path).unwrap();
    assert_eq!(added, b"file:///a A\nfile:///srv/my%20work\n");
    assert_eq!(with_bookmark(&added, path), None);
    assert_eq!(with_bookmark(b"file:///srv/my%20work Labelled\n", path), None);
    assert_eq!(with_bookmark(b"", path).unwrap(), b"file:///srv/my%20work\n");
}

#[test]
fn removes_only_its_lines() {
    let path = Path::new("/srv/my work");
    let mut text = b"garbage line\r\nsftp://host/x Server\n".to_vec();
    text.extend_from_slice(b"file:///srv/my%20work Work\nfile:///b\n\xff\xfe raw\nfile:///srv/my%20work");
    let out = without_bookmark(&text, path).unwrap();
    assert_eq!(out, b"garbage line\r\nsftp://host/x Server\nfile:///b\n\xff\xfe raw\n");
    assert_eq!(without_bookmark(&out, path), None);
    assert_eq!(without_bookmark(b"", path), None);
}

#[test]
fn edits_the_file() {
    let dir = tempfile::tempdir().unwrap();
    let file = dir.path().join("gtk-3.0/bookmarks");
    let path = Path::new("/srv/x");
    edit_file(&file, |text| without_bookmark(text, path)).unwrap();
    assert!(!file.exists());
    edit_file(&file, |text| with_bookmark(text, path)).unwrap();
    assert_eq!(std::fs::read(&file).unwrap(), b"file:///srv/x\n");
    let mode = |p: &Path| std::fs::metadata(p).unwrap().mode() & 0o7777;
    assert_eq!(mode(file.parent().unwrap()), 0o700);

    // An existing file keeps its permissions; one this user may not
    // write is left alone, even though its directory is writable.
    let set = |p: &Path, m: u32| std::fs::set_permissions(p, std::fs::Permissions::from_mode(m)).unwrap();
    set(&file, 0o600);
    edit_file(&file, |text| with_bookmark(text, Path::new("/srv/y"))).unwrap();
    assert_eq!(mode(&file), 0o600);
    set(&file, 0o664);
    edit_file(&file, |text| without_bookmark(text, Path::new("/srv/y"))).unwrap();
    assert_eq!(mode(&file), 0o664);
    set(&file, 0o444);
    assert!(edit_file(&file, |text| with_bookmark(text, Path::new("/srv/z"))).is_err());
    assert_eq!(std::fs::read(&file).unwrap(), b"file:///srv/x\n");
    assert_eq!(mode(&file), 0o444);

    // A symlinked file is written through, the link kept.
    let target = dir.path().join("managed");
    std::fs::write(&target, "file:///kept\n").unwrap();
    let link = dir.path().join("link");
    std::os::unix::fs::symlink(&target, &link).unwrap();
    edit_file(&link, |text| with_bookmark(text, path)).unwrap();
    assert!(std::fs::symlink_metadata(&link).unwrap().file_type().is_symlink());
    assert_eq!(std::fs::read(&target).unwrap(), b"file:///kept\nfile:///srv/x\n");
}
