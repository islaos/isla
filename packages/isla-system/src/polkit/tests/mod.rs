//! The conversation with a helper: what each line and island input does,
//! and the bytes the helper receives (its user, the cookie, then each
//! response on a line of its own).

mod support;

use super::flow::{Outcome, Step};
use super::helper::lines::Line;
use super::queue::Input;
use support::{answer, heard, line, prompt, talk};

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
