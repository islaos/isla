//! A connection's start: `hello`, the wait for `server_info`, and the
//! event and agent directory subscriptions.

use std::time::{Duration, Instant};

use anyhow::{Result, anyhow};
use serde_json::{Value, json};
use tungstenite::Message;
use tungstenite::protocol::frame::coding::CloseCode;

use super::Session;
use crate::daemon::endpoint::Endpoint;
use crate::daemon::socket;
use crate::normalize::str_of;

const HELLO_WAIT: Duration = Duration::from_secs(10);

/// Why a connection could not start.
#[derive(Debug)]
pub enum Refused {
    Denied(String),
    Incompatible,
    Failed(anyhow::Error),
}

pub(super) fn hello(endpoint: &Endpoint) -> Value {
    let mut hello = json!({
        "type": "hello",
        "clientId": format!("isla-paseo-{}", std::process::id()),
        "clientType": "cli",
        "protocolVersion": 1,
        "appVersion": env!("CARGO_PKG_VERSION"),
        "capabilities": {
            "hello_rejection": true,
            "explicit_event_subscriptions": true,
            "selective_agent_timeline": true,
            "all_providers": true,
        },
    });
    if let Some(token) = &endpoint.credential {
        hello["auth"] = json!({ "kind": "localCredential", "token": token });
    }
    hello
}

impl Session<'_> {
    /// Waits for `server_info`; `hello.rejected` or close 4003 refuse.
    pub(super) fn await_info(&mut self) -> std::result::Result<(), Refused> {
        let deadline = Instant::now() + HELLO_WAIT;
        while Instant::now() < deadline {
            let frame = match self.socket.read() {
                Ok(Message::Text(text)) => serde_json::from_str::<Value>(&text).unwrap_or(Value::Null),
                Ok(Message::Close(Some(close))) if close.code == CloseCode::Library(4003) => {
                    return Err(Refused::Incompatible);
                }
                Ok(Message::Close(_)) => return Err(Refused::Failed(anyhow!("closed during hello"))),
                Ok(_) => continue,
                Err(e) if socket::idle(&e) => continue,
                Err(e) => return Err(Refused::Failed(e.into())),
            };
            match str_of(&frame, "type") {
                Some("hello.rejected") if str_of(&frame, "reason") == Some("incompatible_protocol") => {
                    return Err(Refused::Incompatible);
                }
                Some("hello.rejected") => {
                    return Err(Refused::Denied(str_of(&frame, "reason").unwrap_or("rejected").to_owned()));
                }
                Some("session") if frame["message"]["payload"]["status"] == "server_info" => {
                    if let Some(id) = str_of(&frame["message"]["payload"], "serverId") {
                        self.server_id = id.to_owned();
                    }
                    return Ok(());
                }
                _ => {}
            }
        }
        Err(Refused::Failed(anyhow!("no server_info within {HELLO_WAIT:?}")))
    }

    pub(super) fn subscribe(&mut self) -> Result<()> {
        self.tracker.reset();
        self.request(json!({
            "type": "session.events.set_subscription.request",
            "events": ["agent_attention_required", "agent_permission_request", "agent_permission_resolved"],
            "notifications": false,
        }))?;
        self.request(json!({
            "type": "fetch_agents_request",
            "scope": "active",
            "sort": [{ "key": "status_priority", "direction": "asc" }],
            "page": { "limit": 200 },
            "subscribe": {},
        }))
    }
}
