// Tests of ignore rules, limits, content search and cancelling.

use super::*;

#[test]
fn fuzzy_needs_three_chars() {
    assert!(query_ranges("a_b_c.txt", "ab").is_none());
    assert!(query_ranges("a_b_c.txt", "abc").is_some());
}

#[test]
fn ignore_rules() {
    let dir = tree(&[
        ".gitignore",
        "notes.txt",
        "secret-notes.txt",
        "node_modules/pkg/notes-pkg.txt",
        "target/debug/notes-build.txt",
        ".git/notes-git.txt",
        ".hidden/notes-h.txt",
        ".notes-dot.txt",
    ]);
    std::fs::write(dir.path().join(".gitignore"), "secret*\n").unwrap();
    let mut found = names(&search_blocking(dir.path(), "notes", &Opts::default()));
    assert_eq!(found, ["notes.txt"]);
    let hidden = Opts { hidden: true, ..Opts::default() };
    found = names(&search_blocking(dir.path(), "notes", &hidden));
    found.sort();
    assert_eq!(found, [".notes-dot.txt", "notes-h.txt", "notes.txt"]);
}

#[test]
fn limit_stops_the_walk() {
    let dir = tree(&["a1.txt", "a2.txt", "a3.txt", "a4.txt", "a5.txt"]);
    let opts = Opts { limit: 2, ..Opts::default() };
    assert_eq!(search_blocking(dir.path(), "a", &opts).len(), 2);
}

#[test]
fn content_search() {
    let dir = tree(&[]);
    let root = dir.path();
    std::fs::write(root.join("a.txt"), "first\n   the Needle is here  \nlast needle\n").unwrap();
    std::fs::write(root.join("b.bin"), b"\x00\x01needle\n").unwrap();
    std::fs::write(root.join("needle.md"), "no match inside\n").unwrap();
    std::fs::write(root.join("photo.png"), "needle\n").unwrap();
    std::fs::create_dir(root.join("deep")).unwrap();
    let long = format!("{}NEEDLE{}\n", "a".repeat(300), "é".repeat(300));
    std::fs::write(root.join("deep/long.rs"), long).unwrap();

    let opts = Opts { content: true, ..Opts::default() };
    let hits = search_blocking(root, "needle", &opts);
    assert_eq!(names(&hits)[0], "needle.md");
    assert!(hits[0].line.is_none());
    let content: Vec<&Hit> = hits.iter().filter(|h| h.line.is_some()).collect();
    let mut found: Vec<String> =
        content.iter().map(|h| h.path.file_name().unwrap().to_string_lossy().into_owned()).collect();
    found.sort();
    assert_eq!(found, ["a.txt", "long.rs"]);
    let a = content.iter().find(|h| h.path.ends_with("a.txt")).unwrap();
    assert_eq!(a.line.as_ref().unwrap(), &("the Needle is here".to_owned(), 2));
    let long = content.iter().find(|h| h.path.ends_with("long.rs")).unwrap();
    let (line, number) = long.line.as_ref().unwrap();
    assert_eq!(*number, 1);
    assert!(line.chars().count() <= LINE_CHARS);
    assert!(line.contains("NEEDLE"));
    assert!(content.iter().all(|h| h.score < hits[0].score && h.score <= CONTENT_MAX));
    // Short queries skip content search.
    let hits = search_blocking(root, "ne", &opts);
    assert!(hits.iter().all(|h| h.line.is_none()));
}

#[test]
fn cancelled_search_still_finishes() {
    let dir = tree(&["a.txt"]);
    let cancel = AtomicBool::new(true);
    let mut calls = Vec::new();
    run(dir.path(), "a", &Opts::default(), &cancel, &mut |hits, done| calls.push((hits.len(), done)));
    assert_eq!(calls.last().map(|c| c.1), Some(true));
}
