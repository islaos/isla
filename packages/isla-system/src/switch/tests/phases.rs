//! Markers, connections, phases and limits.

use std::time::{Duration, Instant};

use super::feed::{Feed, counts};
use crate::switch::listen::read_line;
use crate::switch::nix::clean_error;
use crate::switch::run::{Phase, Run, STALE, State};

#[test]
fn markers_start_and_end_a_run() {
    let mut feed = Feed::new();
    let start = feed.line(1, r#"{"isla":"switch","phase":"start"}"#);
    assert_eq!(counts(&start), (State::Running, Phase::Evaluating, 0, 0));
    assert_eq!(feed.close(1).state, State::Running, "a marker's connection is no nix connection");
    assert_eq!(feed.line(2, r#"{"isla":"switch","phase":"end","status":0}"#).state, State::Done);
    feed.line(3, r#"{"isla":"switch","phase":"start"}"#);
    let failed = feed.line(4, r#"{"isla":"switch","phase":"end","status":1}"#);
    assert_eq!(
        (failed.state, failed.status, failed.error.as_str()),
        (State::Failed, 1, ""),
        "the island picks the words"
    );
    feed.line(5, r#"{"isla":"switch","phase":"start"}"#);
    let units = feed.line(6, r#"{"isla":"switch","phase":"end","status":4}"#);
    assert_eq!((units.state, units.status), (State::Done, 4), "4: switched, some units failed");
}

#[test]
fn an_unmarked_run_ends_when_nix_disconnects() {
    let mut feed = Feed::new();
    feed.line(1, r#"{"action":"msg","level":3,"msg":"evaluating"}"#);
    feed.line(2, r#"{"action":"msg","level":3,"msg":"another nix"}"#);
    assert_eq!(feed.close(1).state, State::Running, "one nix still connected");
    assert_eq!(feed.close(2).state, State::Done);
}

#[test]
fn building_wins_over_downloading_over_activating() {
    let mut feed = Feed::new();
    feed.line(0, r#"{"isla":"switch","phase":"start"}"#);
    feed.line(1, r#"{"action":"start","id":1,"type":104}"#);
    feed.line(1, r#"{"action":"start","id":2,"type":103}"#);
    feed.line(1, r#"{"action":"result","fields":[0,3,0,0],"id":2,"type":105}"#);
    let both = feed.line(1, r#"{"action":"result","fields":[1,2,0,0],"id":1,"type":105}"#);
    assert_eq!(counts(&both), (State::Running, Phase::Building, 1, 2));
    let builds_done = feed.line(1, r#"{"action":"result","fields":[2,2,0,0],"id":1,"type":105}"#);
    assert_eq!(counts(&builds_done), (State::Running, Phase::Downloading, 0, 3));
    let all_done = feed.line(1, r#"{"action":"result","fields":[3,3,0,0],"id":2,"type":105}"#);
    assert_eq!(all_done.phase, Phase::Downloading, "unchanged while nix is connected");
    assert_eq!(feed.close(1).phase, Phase::Activating);
}

#[test]
fn a_stopped_progress_no_longer_holds_its_phase() {
    let mut feed = Feed::new();
    feed.line(1, r#"{"action":"start","id":1,"type":104}"#);
    feed.line(1, r#"{"action":"start","id":2,"type":103}"#);
    feed.line(1, r#"{"action":"result","fields":[0,3,0,0],"id":2,"type":105}"#);
    feed.line(1, r#"{"action":"result","fields":[1,2,0,0],"id":1,"type":105}"#);
    let stopped = feed.line(1, r#"{"action":"stop","id":1}"#);
    assert_eq!(counts(&stopped), (State::Running, Phase::Downloading, 0, 3));
}

#[test]
fn errors_lose_their_escapes_prefix_and_blank_lines() {
    let text = "\u{1b}[31;1merror:\u{1b}[0m attribute 'x' missing\n\n   at /etc/nixos/flake.nix:3:5:  \n";
    assert_eq!(clean_error(text), "attribute 'x' missing\nat /etc/nixos/flake.nix:3:5:");
    assert_eq!(clean_error(&"y".repeat(700)).chars().count(), 600);
    assert_eq!(clean_error("plain"), "plain");
}

#[test]
fn a_marked_run_left_alone_goes_idle() {
    let now = Instant::now();
    let mut run = Run::new(now);
    assert_eq!(run.stale_in(now), None, "idle: no timer");
    run.start(true, now);
    assert_eq!(run.stale_in(now), Some(STALE));
    run.expire(now + STALE - Duration::from_secs(1));
    assert_eq!(run.snapshot().state, State::Running);
    run.expire(now + STALE);
    assert_eq!(run.snapshot().state, State::Idle);
}

#[test]
fn overlong_lines_are_skipped_whole() {
    let mut input = vec![b'x'; 70_000];
    input.extend_from_slice(b"\n{\"a\":1}\npartial");
    let mut reader = std::io::BufReader::with_capacity(4096, input.as_slice());
    let mut line = Vec::new();
    assert_eq!(read_line(&mut reader, &mut line, 64 << 10).unwrap(), Some(false));
    assert_eq!(read_line(&mut reader, &mut line, 64 << 10).unwrap(), Some(true));
    assert_eq!(line, b"{\"a\":1}");
    assert_eq!(read_line(&mut reader, &mut line, 64 << 10).unwrap(), Some(true));
    assert_eq!(line, b"partial");
    assert_eq!(read_line(&mut reader, &mut line, 64 << 10).unwrap(), None);
}
