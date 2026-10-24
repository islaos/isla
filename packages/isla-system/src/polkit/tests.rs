//! The conversation with a helper: what each line and island input does,
//! and the bytes the helper receives (its user, the cookie, then each
//! response on a line of its own).

use std::collections::HashMap;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::{Duration, Instant};

use zeroize::Zeroizing;

use super::flow::{Outcome, Request, Step, converse};
use super::helper::lines::Line;
use super::helper::{Session, Source};
use super::queue::Input;

/// A helper that writes its argument and every line it reads to `heard`;
/// the test plays the helper's output lines itself.
fn helper(name: &str) -> (PathBuf, PathBuf) {
    let dir = std::env::temp_dir().join(format!("isla-polkit-test-{}-{name}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let heard = dir.join("heard");
    let script = dir.join("helper");
    std::fs::write(&script, format!("#!/bin/sh\necho \"$1\" > {0}\ncat >> {0}\n", heard.display())).unwrap();
    std::fs::set_permissions(&script, std::fs::Permissions::from_mode(0o700)).unwrap();
    (script, heard)
}

/// Waits until the helper has heard exactly `expected` (5 s at most).
fn heard(path: &Path, expected: &str) {
    let deadline = Instant::now() + Duration::from_secs(5);
    let mut text = String::new();
    while Instant::now() < deadline {
        text = std::fs::read_to_string(path).unwrap_or_default();
        if text == expected {
            return;
        }
        std::thread::sleep(Duration::from_millis(10));
    }
    panic!("the helper heard {text:?}, not {expected:?}");
}

fn request(users: Vec<u32>) -> Request {
    Request {
        id: 1,
        action: "org.example.do".into(),
        message: "Authentication is required to do it.".into(),
        icon: String::new(),
        cookie: "cookie-1".into(),
        details: HashMap::new(),
        users,
    }
}

/// Starts the fake helper. A script just written may be held open for
/// writing by another test's fork for a moment (ETXTBSY): try again.
fn open(script: &Path, feed: &Sender<Input>) -> Session {
    for _ in 0..100 {
        match Session::open(&Source::Fake(script.to_owned()), "alice", "cookie-1", 1, feed.clone()) {
            Err(e) if e.kind() == std::io::ErrorKind::ExecutableFileBusy => {
                std::thread::sleep(Duration::from_millis(10));
            }
            other => return other.unwrap(),
        }
    }
    panic!("the fake helper stayed busy");
}

/// Runs one conversation for `users` with a fresh helper; `play` feeds it
/// and may wait on what the helper heard.
fn talk(name: &str, users: Vec<u32>, play: impl FnOnce(&Sender<Input>, &Path)) -> Step {
    let (feed, inputs): (Sender<Input>, Receiver<Input>) = channel();
    let (script, heard_at) = helper(name);
    let session = open(&script, &feed);
    let step = std::thread::scope(|scope| {
        let talking = scope.spawn(move || converse(&request(users), session, 1, &inputs));
        play(&feed, &heard_at);
        talking.join().unwrap()
    });
    if let Some(dir) = heard_at.parent() {
        let _ = std::fs::remove_dir_all(dir);
    }
    step
}

fn line(l: Line) -> Input {
    Input::Line(1, l)
}

fn prompt(text: &str, echo: bool) -> Input {
    line(Line::Prompt { text: text.into(), echo })
}

fn answer(text: &str) -> Input {
    Input::Answer(Zeroizing::new(text.to_owned()))
}

#[test]
fn a_wrong_password_starts_again_after_the_helper_heard_it() {
    let step = talk("wrong", vec![1000], |feed, at| {
        feed.send(prompt("Password: ", false)).unwrap();
        feed.send(answer("hunter2")).unwrap();
        heard(at, "alice\ncookie-1\nhunter2\n");
        feed.send(line(Line::Failure)).unwrap();
    });
    assert_eq!(step, Step::Again);
}

#[test]
fn a_helper_failing_before_any_answer_ends_the_request() {
    let step = talk("early", vec![1000], |feed, _| {
        feed.send(line(Line::Error("The account is locked".into()))).unwrap();
        feed.send(line(Line::Failure)).unwrap();
    });
    assert_eq!(step, Step::Done(Outcome::Failed("helper")));
}

#[test]
fn stale_lines_and_early_answers_change_nothing() {
    let step = talk("stale", vec![1000], |feed, at| {
        feed.send(Input::Line(0, Line::Success)).unwrap();
        feed.send(answer("too-early")).unwrap();
        feed.send(prompt("Password: ", false)).unwrap();
        feed.send(answer("right")).unwrap();
        heard(at, "alice\ncookie-1\nright\n");
        feed.send(line(Line::Success)).unwrap();
    });
    assert_eq!(step, Step::Done(Outcome::Allowed));
}

#[test]
fn a_second_prompt_takes_a_second_answer() {
    let step = talk("two", vec![1000], |feed, at| {
        for input in [prompt("Password: ", false), answer("pw"), prompt("Code: ", true), answer("123456")] {
            feed.send(input).unwrap();
        }
        heard(at, "alice\ncookie-1\npw\n123456\n");
        feed.send(line(Line::Success)).unwrap();
    });
    assert_eq!(step, Step::Done(Outcome::Allowed));
}

#[test]
fn only_a_listed_user_switches() {
    let step = talk("who", vec![1000, 1001], |feed, _| {
        feed.send(Input::Identity(0)).unwrap();
        feed.send(Input::Identity(1001)).unwrap();
    });
    assert_eq!(step, Step::As(1001));
}

#[test]
fn the_island_and_polkitd_end_it() {
    assert_eq!(
        talk("cancel", vec![1000], |feed, _| feed.send(Input::Cancel).unwrap()),
        Step::Done(Outcome::Cancelled)
    );
    let withdrawn = talk("withdraw", vec![1000], |feed, _| feed.send(Input::Withdraw).unwrap());
    assert_eq!(withdrawn, Step::Done(Outcome::Withdrawn));
}
