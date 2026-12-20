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

mod walking;
