//! Regression tests against real nix 2.34 logs (`json-log-path` to a
//! file): an evaluation error thrown deep in a call chain, whose `msg`
//! leads with stack frames and code, and a leaf that fails under two
//! parents, each of which logs its own "1 dependency failed".

use std::collections::HashMap;
use std::time::Instant;

use super::listen::apply;
use super::nix::{Line, parse};
use super::run::{Run, State};

/// `nix build` of a derivation whose name calls a function that throws.
const EVAL: &str = r##"{"action":"msg","column":null,"file":null,"level":0,"line":null,"msg":"\u001b[31;1merror:\u001b[0m\n       … while evaluating the 'name' attribute of a derivation\n\n       … while calling the '\u001b[35;1mtoString\u001b[0m' builtin\n         \u001b[34;1mat \u001b[35;1m/home/user/nix-config/hosts/desktop.nix:6:23\u001b[0m:\n            5| in builtins.derivation {\n            6|   name = \"isla-eval-${toString (wrap (m: m.config.port) module)}\";\n             |                       \u001b[31;1m^\u001b[0m\n            7|   system = builtins.currentSystem;\n\n       … while evaluating the attribute '\u001b[35;1mconfig.port\u001b[0m'\n         \u001b[34;1mat \u001b[35;1m/home/user/nix-config/hosts/desktop.nix:3:25\u001b[0m:\n            2|   pick = n: if n == 0 then throw \"the option services.example.port must be a port number\" else pick (n - 1);\n            3|   module = { config = { port = pick 5; }; };\n             |                         \u001b[31;1m^\u001b[0m\n            4|   wrap = f: x: f x;\n\n       \u001b[35;1m(stack trace truncated; use '--show-trace' to show the full, detailed trace)\u001b[0m\n\n       \u001b[31;1merror:\u001b[0m the option services.example.port must be a port number","raw_msg":"the option services.example.port must be a port number"}"##;

/// The leaf's failure, then its parent's and the top's.
const CHAIN: [&str; 3] = [
    r##"{"action":"msg","level":0,"msg":"\u001b[31;1merror:\u001b[0m Cannot build '\u001b[35;1m/nix/store/yffzgs66kcicwp1iyq41ibl6l7la2fxi-isla-leaf.drv\u001b[0m'.\n       Reason: \u001b[31;1mbuilder failed with exit code 1\u001b[0m.\n       Output paths:\n         \u001b[35;1m/nix/store/3pax8hyjfvyp5rjncxd1w4za5in0cd0b-isla-leaf\u001b[0m\n       Last 2 log lines:\n       > compiling the leaf\n       > leaf.c:3: error: expected ; before }\n       For full logs, run:\n         \u001b[1mnix log /nix/store/yffzgs66kcicwp1iyq41ibl6l7la2fxi-isla-leaf.drv\u001b[0m"}"##,
    r##"{"action":"msg","level":0,"msg":"\u001b[31;1merror:\u001b[0m Cannot build '\u001b[35;1m/nix/store/4xwrm2dks6v1f4h7pr6y6daky7m07hls-isla-mid.drv\u001b[0m'.\n       Reason: \u001b[31;1m1 dependency failed\u001b[0m.\n       Output paths:\n         \u001b[35;1m/nix/store/ijj7zfanlfykdd51izda22s54flcrfab-isla-mid\u001b[0m"}"##,
    r##"{"action":"msg","column":null,"file":null,"level":0,"line":null,"msg":"\u001b[31;1merror:\u001b[0m Cannot build '\u001b[35;1m/nix/store/sgybv5dhmn7v4avz4m7xxh5391h5yfr9-isla-top.drv\u001b[0m'.\n       Reason: \u001b[31;1m1 dependency failed\u001b[0m.\n       Output paths:\n         \u001b[35;1m/nix/store/wwfp30sfr5x83lkqqjlww53m6hav8kv7-isla-top\u001b[0m","raw_msg":"Cannot build '\u001b[35;1m/nix/store/sgybv5dhmn7v4avz4m7xxh5391h5yfr9-isla-top.drv\u001b[0m'.\nReason: \u001b[31;1m1 dependency failed\u001b[0m.\nOutput paths:\n  \u001b[35;1m/nix/store/wwfp30sfr5x83lkqqjlww53m6hav8kv7-isla-top\u001b[0m"}"##,
];

/// nix printing a failed json-log-path connect, which fails nothing.
const IGNORED: &str = r##"{"action":"msg","level":0,"msg":"\u001b[31;1merror (ignored):\u001b[0m cannot connect to socket at '/run/user/1000/isla/switch.sock': Connection refused"}"##;

fn feed(lines: &[&str]) -> Run {
    let now = Instant::now();
    let mut run = Run::new(now);
    let mut activities = HashMap::new();
    run.start(true, now);
    for line in lines {
        apply(&mut run, 1, &mut activities, parse(line.as_bytes()).expect(line), now);
    }
    run.end(1, now);
    run
}

#[test]
fn an_evaluation_error_shows_its_own_words_not_the_stack() {
    let snapshot = feed(&[EVAL]).snapshot();
    assert_eq!(snapshot.state, State::Failed);
    assert_eq!(snapshot.error, "the option services.example.port must be a port number");
}

#[test]
fn the_failing_leaf_wins_over_its_parents() {
    let error = feed(&CHAIN).snapshot().error;
    let lines: Vec<&str> = error.lines().collect();
    assert_eq!(lines[0], "Cannot build 'isla-leaf.drv'.");
    assert_eq!(lines[1], "Reason: builder failed with exit code 1.");
    assert!(error.contains("> leaf.c:3: error: expected ; before }"), "{error}");
    assert!(!error.contains("dependency failed"));
    assert!(!error.contains("/nix/store/"));
}

#[test]
fn an_ignored_error_is_no_failure() {
    assert_eq!(parse(IGNORED.as_bytes()), Some(Line::Other));
    let now = Instant::now();
    let mut run = Run::new(now);
    run.start(true, now);
    apply(&mut run, 1, &mut HashMap::new(), parse(IGNORED.as_bytes()).unwrap(), now);
    run.end(0, now);
    let snapshot = run.snapshot();
    assert_eq!((snapshot.state, snapshot.error.as_str()), (State::Done, ""));
}
