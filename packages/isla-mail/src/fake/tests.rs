//! Fake mode against its fixture: the list's query subset and paging,
//! acts, sends and `fakeArrive` through the rules.

use serde_json::{Value, json};

use super::state::State;
use super::{Out, controls, fixture, reads, writes};
use crate::proto::Req;

fn state() -> State {
    fixture::load(concat!(env!("CARGO_MANIFEST_DIR"), "/fixtures/mock.json"), 1_800_000_000_000).unwrap()
}

fn req(args: Value) -> Req {
    let mut line = args;
    line["id"] = 1.into();
    Req::parse(&line.to_string()).unwrap()
}

fn threads(out: &Out) -> Vec<String> {
    out.result["threads"]
        .as_array()
        .unwrap()
        .iter()
        .map(|t| t["subject"].as_str().unwrap().to_owned())
        .collect()
}

#[test]
fn list_filters_with_the_query_subset() {
    let mut s = state();
    let base = json!({"cmd": "list", "account": "account_1", "box": "inbox", "category": "primary"});
    let all = reads::list(&mut s, &req(base.clone())).unwrap();
    assert_eq!(threads(&all)[0], "Sunday dinner");
    let mut search = base.clone();
    search["query"] = "has:attachment is:unread".into();
    assert_eq!(threads(&reads::list(&mut s, &req(search)).unwrap()), ["Lake weekend plan"]);
    let mut from = base;
    from["query"] = "from:mira".into();
    assert_eq!(threads(&reads::list(&mut s, &req(from)).unwrap()), ["Coffee Thursday?"]);
}

#[test]
fn list_pages_cover_every_thread_once() {
    let mut s = state();
    let (mut cursor, mut seen) = (String::new(), Vec::new());
    loop {
        let args = json!({"cmd": "list", "account": "account_1", "box": "all", "limit": 4, "cursor": cursor});
        let out = reads::list(&mut s, &req(args)).unwrap();
        seen.extend(threads(&out));
        if !out.result["more"].as_bool().unwrap() {
            break;
        }
        cursor = out.result["cursor"].as_str().unwrap().to_owned();
    }
    let mut unique = seen.clone();
    unique.sort();
    unique.dedup();
    assert_eq!(unique.len(), seen.len());
    assert_eq!(seen.len(), 26);
}

#[test]
fn archive_and_trash_move_whole_threads() {
    let mut s = state();
    let list =
        json!({"cmd": "list", "account": "account_1", "box": "inbox", "category": "primary", "limit": 1});
    let first = reads::list(&mut s, &req(list.clone())).unwrap().result["threads"][0]["id"].clone();
    writes::act(
        &mut s,
        &req(json!({"cmd": "act", "account": "account_1", "op": "archive", "threads": [first]})),
    )
    .unwrap();
    let next = reads::list(&mut s, &req(list)).unwrap();
    assert_ne!(next.result["threads"][0]["id"], first);
    let bad = json!({"cmd": "act", "account": "account_1", "op": "explode", "threads": [first]});
    assert!(writes::act(&mut s, &req(bad)).is_err());
}

#[test]
fn arrivals_notify_by_rule() {
    let mut s = state();
    let rules = json!({"cmd": "notify", "mode": "rules", "rules": [{"category": "primary", "from": "boss"}, {"query": "urgent"}]});
    controls::notify(&mut s, &req(rules)).unwrap();
    let arrive = |s: &mut State, from: &str, subject: &str, category: &str| {
        let args = json!({"cmd": "fakeArrive", "account": "account_1", "from": {"name": from, "email": format!("{from}@x.example")},
            "subject": subject, "text": "", "category": category});
        controls::fake_arrive(s, &req(args)).unwrap()
    };
    let out = arrive(&mut s, "boss", "Hello", "primary");
    assert_eq!(out.result["rule"], 0);
    assert_eq!(out.events[0].0, "newMail");
    let out = arrive(&mut s, "boss", "Hello", "social");
    assert_eq!(out.result["rule"], Value::Null);
    assert!(out.events.iter().all(|(name, _)| *name != "newMail"));
    assert_eq!(arrive(&mut s, "shop", "Urgent sale", "promotions").result["rule"], 1);
    let unread = out.events.iter().find(|(name, _)| *name == "unread").unwrap();
    assert_eq!(unread.1["watched"], 1);
}

#[test]
fn a_reply_is_filed_in_sent_in_its_thread() {
    let mut s = state();
    let source = s.mails.iter().find(|m| m.subject == "Coffee Thursday?").unwrap().clone();
    let args = json!({"cmd": "send", "account": "account_1", "mode": "reply", "source": source.id,
        "to": ["Mira Okafor <mira.okafor@mailbox.example>"], "text": "See you!"});
    writes::send(&mut s, &req(args)).unwrap();
    let sent = s.mails.last().unwrap();
    assert_eq!(
        (sent.thread.as_str(), sent.subject.as_str()),
        (source.thread.as_str(), "Re: Coffee Thursday?")
    );
    assert!(sent.in_box("sent") && sent.text.contains("> Are we still on"));
    let forced = json!({"cmd": "fakeState", "account": "account_1", "state": "reauth"});
    controls::fake_state(&mut s, &req(forced)).unwrap();
    let err = reads::boxes(&mut s, &req(json!({"cmd": "boxes", "account": "account_1"}))).err().unwrap();
    assert_eq!(err.downcast_ref::<crate::proto::Failure>().unwrap().code, "reauth");
}
