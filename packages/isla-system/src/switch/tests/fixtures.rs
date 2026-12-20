//! The sandbox fixtures and the line parser.

use super::data::{FAIL, OK};
use super::feed::{Feed, counts};
use crate::switch::nix::{Line, parse};
use crate::switch::run::{Phase, State};

#[test]
fn parses_markers_and_nix_lines() {
    assert_eq!(parse(br#"{"isla":"switch","phase":"start"}"#), Some(Line::Start));
    assert_eq!(parse(br#"{"isla":"switch","phase":"end","status":1}"#), Some(Line::End(1)));
    assert_eq!(parse(br#"{"isla":"switch","phase":"end"}"#), None, "an end needs its status");
    assert_eq!(parse(br#"{"isla":"other","phase":"start"}"#), None);
    let stop = br#"@nix {"action":"stop","id":7}"#;
    assert_eq!(parse(stop), Some(Line::Stop { id: 7 }), "the @nix prefix is dropped");
    let progress = br#"{"action":"result","fields":[2,8,1,0],"id":5,"type":105}"#;
    assert_eq!(parse(progress), Some(Line::Progress { id: 5, done: 2, expected: 8 }));
    assert_eq!(parse(br#"{"action":"result","fields":[101,0],"id":5,"type":106}"#), Some(Line::Other));
    assert_eq!(parse(br#"{"action":"msg","level":3,"msg":"hi"}"#), Some(Line::Other));
    assert_eq!(parse(b"{not json"), None);
    assert_eq!(parse(b"[1,2]"), None);
}

#[test]
fn the_ok_fixture_builds_then_activates_then_ends() {
    let mut feed = Feed::new();
    feed.line(0, r#"{"isla":"switch","phase":"start"}"#);
    feed.close(0);
    let mut seen = Vec::new();
    for text in OK.lines() {
        seen.push(counts(&feed.line(1, text)));
    }
    assert_eq!(seen[0], (State::Running, Phase::Evaluating, 0, 0));
    assert!(seen.contains(&(State::Running, Phase::Building, 0, 1)));
    assert!(seen.contains(&(State::Running, Phase::Building, 4, 8)));
    assert!(seen.contains(&(State::Running, Phase::Building, 7, 8)));
    assert_eq!(
        seen.last(),
        Some(&(State::Running, Phase::Building, 7, 8)),
        "unchanged while nix is connected"
    );
    assert_eq!(
        counts(&feed.close(1)),
        (State::Running, Phase::Activating, 7, 8),
        "a marked run waits for its end"
    );
    feed.line(2, r#"{"isla":"switch","phase":"end","status":0}"#);
    let done = feed.close(2);
    assert_eq!((done.state, done.error.as_str()), (State::Done, ""));
}

#[test]
fn the_fail_fixture_fails_with_the_cleaned_error() {
    let mut feed = Feed::new();
    for text in FAIL.lines() {
        feed.line(1, text);
    }
    assert_eq!(feed.run.snapshot().state, State::Running);
    let failed = feed.close(1);
    assert_eq!(failed.state, State::Failed, "an unmarked run ends with its connection");
    let lines: Vec<&str> = failed.error.lines().collect();
    assert_eq!(
        lines,
        [
            "Cannot build 'isla-fixture-top.drv'.",
            "Reason: builder failed with exit code 1.",
            "Last 2 log lines:",
            "> error: fixture failed on purpose",
        ],
        "no output paths, no full logs hint, no store hashes"
    );
    assert_eq!(failed.status, 1);
    assert!(!failed.error.contains('\u{1b}'));
}
