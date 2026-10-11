//! Tests of real mode against a scripted WebSocket server standing in for
//! the daemon: the hello, the subscriptions, the response frame, and the
//! refusals; plus the listen addresses paseo.pid may hold.

use std::net::{TcpListener, TcpStream};
use std::sync::mpsc;
use std::thread;
use std::time::Duration;

use serde_json::{Value, json};
use tungstenite::{Message, WebSocket};

use super::endpoint::{Endpoint, Listen, parse_listen};
use super::serve;
use super::session::{Refused, Session};
use crate::proto::Req;
use crate::tracker::Tracker;

type Peer = WebSocket<TcpStream>;

fn read(peer: &mut Peer) -> Value {
    loop {
        if let Message::Text(text) = peer.read().unwrap() {
            return serde_json::from_str(&text).unwrap();
        }
    }
}

fn write(peer: &mut Peer, frame: Value) {
    peer.send(Message::text(frame.to_string())).unwrap();
}

/// A one-connection server running `script`; its endpoint.
fn daemon(script: impl FnOnce(Peer) + Send + 'static) -> (Endpoint, thread::JoinHandle<()>) {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let addr = listener.local_addr().unwrap().to_string();
    let handle = thread::spawn(move || {
        let (stream, _) = listener.accept().unwrap();
        script(tungstenite::accept(stream).unwrap());
    });
    let token = "A".repeat(43);
    (Endpoint { listen: Listen::Tcp(addr), server_id: "srv_pid".into(), credential: Some(token) }, handle)
}

fn waiting_agent() -> Value {
    json!({ "agent": {
        "id": "a1", "provider": "codex", "cwd": "/w", "status": "running", "title": "Audit",
        "pendingPermissions": [{ "id": "p1", "kind": "tool", "name": "shell",
            "detail": { "type": "shell", "command": "ls" },
            "actions": [{ "id": "once", "label": "Allow once", "behavior": "allow" }] }],
        "labels": {},
    }, "project": { "projectName": "Paseo", "workspaceName": "main" } })
}

#[test]
fn speaks_hello_subscribes_and_sends_the_response() {
    let (seen_tx, seen) = mpsc::channel::<Value>();
    let (endpoint, server) = daemon(move |mut peer| {
        let hello = read(&mut peer);
        seen_tx.send(hello).unwrap();
        let info = json!({ "status": "server_info", "serverId": "srv_live" });
        write(&mut peer, json!({ "type": "session", "message": { "type": "status", "payload": info } }));
        let events = read(&mut peer)["message"].clone();
        let fetch = read(&mut peer)["message"].clone();
        seen_tx.send(events).unwrap();
        seen_tx.send(fetch).unwrap();
        let payload = json!({ "requestId": "x", "entries": [waiting_agent()], "pageInfo": {} });
        write(
            &mut peer,
            json!({ "type": "session", "message": { "type": "fetch_agents_response", "payload": payload } }),
        );
        loop {
            let frame = read(&mut peer);
            if frame["message"]["type"] == "agent_permission_response" {
                seen_tx.send(frame["message"].clone()).unwrap();
                break;
            }
        }
    });
    let (requests_tx, requests) = mpsc::channel();
    thread::spawn(move || {
        thread::sleep(Duration::from_millis(400));
        let line = r#"{"id":1,"cmd":"respond","agentId":"a1","requestId":"p1","actionId":"once"}"#;
        requests_tx.send(Req::parse(line).unwrap()).unwrap();
        thread::sleep(Duration::from_secs(5));
    });
    let mut tracker = Tracker::default();
    let mut session = Session::open(&endpoint, &mut tracker).map_err(|e| format!("{e:?}")).unwrap();
    assert_eq!(session.server_id, "srv_live", "server_info wins over paseo.pid");
    let ended = session.run(&requests, serve);
    assert!(ended.is_err(), "the server closing ends the session");
    server.join().unwrap();

    let hello = seen.recv().unwrap();
    assert_eq!((hello["type"].as_str(), hello["clientType"].as_str()), (Some("hello"), Some("cli")));
    assert_eq!(hello["auth"], json!({ "kind": "localCredential", "token": "A".repeat(43) }));
    assert_eq!(hello["capabilities"]["explicit_event_subscriptions"], true);
    let events = seen.recv().unwrap();
    assert_eq!(events["type"], "session.events.set_subscription.request");
    assert_eq!(events["notifications"], false);
    assert!(events["events"].as_array().unwrap().contains(&json!("agent_permission_request")));
    let fetch = seen.recv().unwrap();
    assert_eq!(
        (fetch["type"].as_str(), fetch["scope"].as_str()),
        (Some("fetch_agents_request"), Some("active"))
    );
    assert!(fetch["subscribe"].is_object());
    let response = seen.recv().unwrap();
    assert_eq!(response["agentId"], "a1");
    assert_eq!(response["requestId"], "p1");
    assert_eq!(response["response"], json!({ "behavior": "allow", "selectedActionId": "once" }));
}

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
