//! Tests of the switch run against excerpts of the sandbox fixtures
//! (`sandbox/fakes/switch/switch-ok.jsonl`, `switch-fail.jsonl`), inline
//! because the package's build sees only `src/`.

use std::collections::HashMap;
use std::time::{Duration, Instant};

use super::listen::{apply, read_line};
use super::nix::{Line, clean_error, parse};
use super::run::{Phase, Run, STALE, Snapshot, State};

/// switch-ok.jsonl: one `nix build` of 7 derivations, progress lines only.
const OK: &str = r#"{"action":"msg","level":3,"msg":"these 7 derivations will be built:"}
{"action":"start","id":8581181448650795,"level":0,"parent":0,"text":"","type":102}
{"action":"start","id":8581181448650796,"level":0,"parent":0,"text":"","type":104}
{"action":"start","id":8581181448650797,"level":0,"parent":0,"text":"","type":103}
{"action":"result","fields":[0,0,0,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[0,0,0,0],"id":8581181448650797,"type":105}
{"action":"result","fields":[101,0],"id":8581181448650795,"type":106}
{"action":"result","fields":[0,1,0,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[0,7,0,0],"id":8581181448650796,"type":105}
{"action":"start","fields":["/nix/store/y6mxifm0qkpicnwsfybv1ya62ljxgsf1-isla-fixture-1.drv","",1,1],"id":8581181448650799,"level":3,"parent":0,"text":"building","type":105}
{"action":"result","fields":[0,7,1,0],"id":8581181448650796,"type":105}
{"action":"result","fields":["building part 1"],"id":8581181448650799,"type":101}
{"action":"result","fields":[1,8,1,0],"id":8581181448650796,"type":105}
{"action":"stop","id":8581181448650799}
{"action":"result","fields":[4,8,1,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[6,8,0,0],"id":8581181448650796,"type":105}
{"action":"result","fields":[7,8,0,0],"id":8581181448650796,"type":105}
{"action":"stop","id":8581181448650797}
{"action":"stop","id":8581181448650796}
{"action":"stop","id":8581181448650795}"#;

/// switch-fail.jsonl: the top derivation fails, then nix's level 0 error.
const FAIL: &str = r#"{"action":"start","id":8602007745069100,"level":0,"parent":0,"text":"","type":104}
{"action":"start","id":8602007745069101,"level":0,"parent":0,"text":"","type":103}
{"action":"result","fields":[6,7,1,0],"id":8602007745069100,"type":105}
{"action":"result","fields":["error: fixture failed on purpose"],"id":8602007745069109,"type":101}
{"action":"result","fields":[6,7,0,1],"id":8602007745069100,"type":105}
{"action":"stop","id":8602007745069101}
{"action":"stop","id":8602007745069100}
{"action":"msg","column":null,"file":null,"level":0,"line":null,"msg":"\u001b[31;1merror:\u001b[0m Cannot build '\u001b[35;1m/nix/store/yvcqnkyysp0g6qnzxf8m27g8vb0a9bcm-isla-fixture-top.drv\u001b[0m'.\n       Reason: \u001b[31;1mbuilder failed with exit code 1\u001b[0m.\n       Output paths:\n         \u001b[35;1m/nix/store/6mqr25qlizq8gp53f03ckhm41wr4ckg2-isla-fixture-top\u001b[0m\n       Last 2 log lines:\n       > error: fixture failed on purpose\nFor full logs, run:\n  \u001b[1mnix log /nix/store/yvcqnkyysp0g6qnzxf8m27g8vb0a9bcm-isla-fixture-top.drv\u001b[0m"}"#;

/// A run fed line by line, as one connection's reader feeds it.
struct Feed {
    run: Run,
    activities: HashMap<u64, HashMap<u64, u64>>,
    now: Instant,
}

impl Feed {
    fn new() -> Feed {
        let now = Instant::now();
        Feed { run: Run::new(now), activities: HashMap::new(), now }
    }

    fn line(&mut self, conn: u64, text: &str) -> Snapshot {
        let line = parse(text.as_bytes()).expect(text);
        apply(&mut self.run, conn, self.activities.entry(conn).or_default(), line, self.now);
        self.run.snapshot()
    }

    fn close(&mut self, conn: u64) -> Snapshot {
        self.run.closed(conn, self.now);
        self.run.snapshot()
    }
}

fn counts(snapshot: &Snapshot) -> (State, Phase, u64, u64) {
    (snapshot.state, snapshot.phase, snapshot.done, snapshot.expected)
}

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
