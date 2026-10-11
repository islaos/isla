//! One connection's life: `hello` and its `server_info`, the event and
//! agent directory subscriptions, then frames into the tracker, the
//! running agents' timelines followed for their verbs, a `ping` every
//! 15 s and the island's requests served between reads.

use std::sync::mpsc::{Receiver, TryRecvError};
use std::time::{Duration, Instant};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};
use tungstenite::Message;
use tungstenite::protocol::frame::coding::CloseCode;

use super::endpoint::Endpoint;
use super::socket::{self, Socket};
use crate::normalize::str_of;
use crate::proto::Req;
use crate::tracker::{self, Tracker};

const PING_EVERY: Duration = Duration::from_secs(15);
/// No frame for this long (pongs included): the daemon is gone.
const SILENT: Duration = Duration::from_secs(40);
const HELLO_WAIT: Duration = Duration::from_secs(10);
/// At most this many timelines followed at once.
const WATCH_MAX: usize = 20;

/// Why a connection could not start.
#[derive(Debug)]
pub enum Refused {
    Denied(String),
    Incompatible,
    Failed(anyhow::Error),
}

pub struct Session<'a> {
    socket: Socket,
    tracker: &'a mut Tracker,
    pub server_id: String,
    watched: Vec<String>,
    next: u64,
    last_in: Instant,
    last_ping: Instant,
}

fn hello(endpoint: &Endpoint) -> Value {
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

impl<'a> Session<'a> {
    pub fn open(endpoint: &Endpoint, tracker: &'a mut Tracker) -> std::result::Result<Self, Refused> {
        let socket = socket::connect(&endpoint.listen).map_err(Refused::Failed)?;
        let now = Instant::now();
        let mut session = Session {
            socket,
            tracker,
            server_id: endpoint.server_id.clone(),
            watched: Vec::new(),
            next: 0,
            last_in: now,
            last_ping: now,
        };
        session.send(&hello(endpoint)).map_err(Refused::Failed)?;
        session.await_info()?;
        session.subscribe().map_err(Refused::Failed)?;
        Ok(session)
    }

    fn send(&mut self, frame: &Value) -> Result<()> {
        self.socket.send(Message::text(frame.to_string()))?;
        Ok(())
    }

    fn request(&mut self, mut message: Value) -> Result<()> {
        self.next += 1;
        message["requestId"] = json!(format!("isla-{}", self.next));
        self.send(&json!({ "type": "session", "message": message }))
    }

    /// Waits for `server_info`; `hello.rejected` or close 4003 refuse.
    fn await_info(&mut self) -> std::result::Result<(), Refused> {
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

    fn subscribe(&mut self) -> Result<()> {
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

    /// Serves `requests` and reads frames until the connection ends.
    pub fn run(&mut self, requests: &Receiver<Req>, serve: impl Fn(&mut Self, Req)) -> Result<()> {
        loop {
            loop {
                match requests.try_recv() {
                    Ok(req) => serve(self, req),
                    Err(TryRecvError::Empty) => break,
                    Err(TryRecvError::Disconnected) => std::process::exit(0),
                }
            }
            self.read()?;
            let now = tracker::now();
            tracker::emit(self.tracker.tick(now));
            self.keep_alive()?;
            self.follow()?;
        }
    }

    fn read(&mut self) -> Result<()> {
        match self.socket.read() {
            Ok(Message::Text(text)) => {
                self.last_in = Instant::now();
                let frame: Value = serde_json::from_str(&text).unwrap_or(Value::Null);
                if str_of(&frame, "type") == Some("session") {
                    tracker::emit(self.tracker.handle(&frame["message"], tracker::now()));
                }
                Ok(())
            }
            Ok(Message::Close(close)) => bail!("closed by the daemon: {close:?}"),
            Ok(_) => {
                self.last_in = Instant::now();
                Ok(())
            }
            Err(e) if socket::idle(&e) => Ok(()),
            Err(e) => Err(e.into()),
        }
    }

    fn keep_alive(&mut self) -> Result<()> {
        if self.last_in.elapsed() > SILENT {
            bail!("no frame from the daemon in {SILENT:?}");
        }
        if self.last_ping.elapsed() >= PING_EVERY {
            self.last_ping = Instant::now();
            self.send(&json!({ "type": "ping" }))?;
        }
        Ok(())
    }

    /// Follows the timelines of the running agents (their verbs). Each
    /// set replaces the last one (a legacy, non-owned subscription).
    fn follow(&mut self) -> Result<()> {
        let mut running = self.tracker.running();
        running.truncate(WATCH_MAX);
        if running == self.watched {
            return Ok(());
        }
        self.watched = running.clone();
        self.request(json!({ "type": "agent.timeline.set_subscription.request", "agentIds": running }))
    }

    pub fn tracker(&mut self) -> &mut Tracker {
        self.tracker
    }

    /// Sends one session message built by the tracker.
    pub fn deliver(&mut self, message: Value) -> Result<()> {
        self.send(&json!({ "type": "session", "message": message }))
    }
}
