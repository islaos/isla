//! Tests of name scoring, ignore rules, limits, cancelling and content search.

use std::sync::atomic::AtomicBool;

use super::content::{CONTENT_MAX, LINE_CHARS};
use super::query::{BOUNDARY, FUZZY_MAX, FUZZY_MIN, NameQuery, PREFIX, STEM, fold};
use super::{Hit, Opts, run, search_blocking};

fn tree(files: &[&str]) -> tempfile::TempDir {
    let dir = tempfile::tempdir().unwrap();
    for file in files {
        let path = dir.path().join(file);
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(&path, b"x").unwrap();
    }
    dir
}

fn names(hits: &[Hit]) -> Vec<String> {
    hits.iter().map(|h| h.path.file_name().unwrap().to_string_lossy().into_owned()).collect()
}

fn query_ranges(name: &str, query: &str) -> Option<(i64, Vec<[usize; 2]>)> {
    let orig: Vec<char> = name.chars().collect();
    let folded: Vec<char> = orig.iter().map(|&c| fold(c)).collect();
    NameQuery::new(query)?.score(&orig, &folded)
}

#[test]
fn scoring_order() {
    let dir =
        tree(&["r_e_p_o_r_t.txt", "myreport.txt", "my-report.txt", "report-2024.txt", "report", "other.txt"]);
    let hits = search_blocking(dir.path(), "report", &Opts::default());
    assert_eq!(
        names(&hits),
        ["report", "report-2024.txt", "my-report.txt", "myreport.txt", "r_e_p_o_r_t.txt"]
    );
    // The class decides, whatever the bonuses.
    assert!(
        hits.windows(2).all(|w| w[0].score - w[1].score >= 50),
        "{:?}",
        hits.iter().map(|h| h.score).collect::<Vec<_>>()
    );
}

#[test]
fn camel_case_and_digits_are_word_starts() {
    assert_eq!(query_ranges("myReport.txt", "report").unwrap().0, BOUNDARY);
    assert_eq!(query_ranges("scan2024.pdf", "2024").unwrap().0, BOUNDARY);
    assert_eq!(query_ranges("notes.md", "notes").unwrap().0, STEM);
}

#[test]
fn multi_token() {
    let dir = tree(&["annual report 2024.pdf", "report.pdf", "annual.pdf", "x/annual-sales/report.txt"]);
    let hits = search_blocking(dir.path(), "report annual", &Opts::default());
    assert_eq!(names(&hits), ["annual report 2024.pdf"]);
    assert_eq!(hits[0].ranges, [[0, 6], [7, 13]]);
    // Typed in order, the phrase itself matches as a prefix.
    let (score, ranges) = query_ranges("annual report 2024.pdf", "annual  REPORT").unwrap();
    assert_eq!((score, ranges), (PREFIX, vec![[0, 13]]));
}

#[test]
fn ranges_in_non_ascii_names() {
    assert_eq!(query_ranges("Relatório Final.odt", "relatorio fin").unwrap(), (PREFIX, vec![[0, 13]]));
    assert_eq!(query_ranges("café.txt", "CAFE").unwrap(), (STEM, vec![[0, 4]]));
    // Offsets count chars, not bytes: the emoji is one char.
    assert_eq!(query_ranges("😀 Notas.txt", "notas").unwrap(), (BOUNDARY, vec![[2, 7]]));
    assert_eq!(query_ranges("São Paulo ação.txt", "acao").unwrap(), (BOUNDARY, vec![[10, 14]]));
    // Fuzzy: the tightest alignment wins, offsets still in chars.
    let (score, ranges) = query_ranges("Ñandú_über.md", "ndub").unwrap();
    assert!((FUZZY_MIN..=FUZZY_MAX).contains(&score));
    assert_eq!(ranges, [[2, 5], [7, 8]]);
    let wide = format!("é{}bc.txt", "_".repeat(20));
    assert!(query_ranges(&wide, "ebc").is_none(), "spans wider than 4x the query do not match");
}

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
