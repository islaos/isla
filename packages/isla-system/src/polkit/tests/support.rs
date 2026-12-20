//! Test helpers: a fake helper script, and one scripted conversation.

use std::collections::HashMap;
use std::os::unix::fs::PermissionsExt;
use std::path::{Path, PathBuf};
use std::sync::mpsc::{Receiver, Sender, channel};
use std::time::{Duration, Instant};

use zeroize::Zeroizing;

use crate::polkit::flow::{Request, Step, converse};
use crate::polkit::helper::lines::Line;
use crate::polkit::helper::{Session, Source};
use crate::polkit::queue::Input;

/// A helper that writes its argument and every line it reads to `heard`;
/// the test plays the helper's output lines itself.
pub(super) fn helper(name: &str) -> (PathBuf, PathBuf) {
    let dir = std::env::temp_dir().join(format!("isla-polkit-test-{}-{name}", std::process::id()));
    std::fs::create_dir_all(&dir).unwrap();
    let heard = dir.join("heard");
    let script = dir.join("helper");
    std::fs::write(&script, format!("#!/bin/sh\necho \"$1\" > {0}\ncat >> {0}\n", heard.display())).unwrap();
    std::fs::set_permissions(&script, std::fs::Permissions::from_mode(0o700)).unwrap();
    (script, heard)
}

/// Waits until the helper has heard exactly `expected` (5 s at most).
pub(super) fn heard(path: &Path, expected: &str) {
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

pub(super) fn request(users: Vec<u32>) -> Request {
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
pub(super) fn open(script: &Path, feed: &Sender<Input>) -> Session {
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
pub(super) fn talk(name: &str, users: Vec<u32>, play: impl FnOnce(&Sender<Input>, &Path)) -> Step {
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

pub(super) fn line(l: Line) -> Input {
    Input::Line(1, l)
}

pub(super) fn prompt(text: &str, echo: bool) -> Input {
    line(Line::Prompt { text: text.into(), echo })
}

pub(super) fn answer(text: &str) -> Input {
    Input::Answer(Zeroizing::new(text.to_owned()))
}
