//! Tests of the refusals and the listen addresses paseo.pid may hold.

use serde_json::json;

use super::*;
use crate::daemon::endpoint::parse_listen;
use crate::daemon::session::{Refused, Session};
use crate::tracker::Tracker;

#[test]
fn a_rejected_hello_is_denied() {
    let (endpoint, server) = daemon(|mut peer| {
        read(&mut peer);
        write(
            &mut peer,
            json!({ "type": "hello.rejected", "reason": "incorrect_password", "accepts": ["password"] }),
        );
        let _ = peer.read();
    });
    let mut tracker = Tracker::default();
    match Session::open(&endpoint, &mut tracker) {
        Err(Refused::Denied(reason)) => assert_eq!(reason, "incorrect_password"),
        Err(other) => panic!("expected denied, got {other:?}"),
        Ok(_) => panic!("expected denied, got a session"),
    }
    server.join().unwrap();
}

#[test]
fn listen_addresses() {
    assert_eq!(parse_listen("127.0.0.1:6767"), Some(Listen::Tcp("127.0.0.1:6767".into())));
    assert_eq!(parse_listen("6767"), Some(Listen::Tcp("127.0.0.1:6767".into())));
    assert_eq!(parse_listen("tcp://localhost:7000"), Some(Listen::Tcp("localhost:7000".into())));
    assert_eq!(parse_listen("/run/paseo.sock"), Some(Listen::Unix("/run/paseo.sock".into())));
    assert_eq!(parse_listen("unix:///run/p.sock"), Some(Listen::Unix("/run/p.sock".into())));
    assert_eq!(parse_listen(" "), None);
}
