//! Helpers for the daemon tests: a scripted WebSocket server standing in
//! for the daemon.

use std::net::{TcpListener, TcpStream};
use std::thread;

use serde_json::{Value, json};
use tungstenite::{Message, WebSocket};

use super::endpoint::{Endpoint, Listen};

mod handshake;
mod refusals;

pub(super) type Peer = WebSocket<TcpStream>;

pub(super) fn read(peer: &mut Peer) -> Value {
    loop {
        if let Message::Text(text) = peer.read().unwrap() {
            return serde_json::from_str(&text).unwrap();
        }
    }
}

pub(super) fn write(peer: &mut Peer, frame: Value) {
    peer.send(Message::text(frame.to_string())).unwrap();
}

/// A one-connection server running `script`; its endpoint.
pub(super) fn daemon(script: impl FnOnce(Peer) + Send + 'static) -> (Endpoint, thread::JoinHandle<()>) {
    let listener = TcpListener::bind("127.0.0.1:0").unwrap();
    let addr = listener.local_addr().unwrap().to_string();
    let handle = thread::spawn(move || {
        let (stream, _) = listener.accept().unwrap();
        script(tungstenite::accept(stream).unwrap());
    });
    let token = "A".repeat(43);
    (Endpoint { listen: Listen::Tcp(addr), server_id: "srv_pid".into(), credential: Some(token) }, handle)
}

pub(super) fn waiting_agent() -> Value {
    json!({ "agent": {
        "id": "a1", "provider": "codex", "cwd": "/w", "status": "running", "title": "Audit",
        "pendingPermissions": [{ "id": "p1", "kind": "tool", "name": "shell",
            "detail": { "type": "shell", "command": "ls" },
            "actions": [{ "id": "once", "label": "Allow once", "behavior": "allow" }] }],
        "labels": {},
    }, "project": { "projectName": "Paseo", "workspaceName": "main" } })
}
