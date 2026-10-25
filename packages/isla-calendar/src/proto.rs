//! The wire: one JSON object per line on stdout, shared by every thread.
//! See PROTOCOL.md.

use std::fmt::Display;
use std::io::Write;

use anyhow::{Context, Result, anyhow};
use serde_json::{Map, Value, json};

/// Writes one line. Every message is a single `write_all` under stdout's
/// lock, so lines from different threads never interleave.
pub fn send(value: &Value) {
    let mut line = value.to_string();
    line.push('\n');
    let mut out = std::io::stdout().lock();
    if out.write_all(line.as_bytes()).and_then(|_| out.flush()).is_err() {
        // The island went away; nobody is left to report to.
        std::process::exit(0);
    }
}

/// `{"event": name, ...fields}`; `fields` must be an object (or null). A
/// `snapshot` goes through the derived view (view/), which takes it in.
pub fn event(name: &str, fields: Value) {
    let mut map = match fields {
        Value::Object(map) => map,
        _ => Map::new(),
    };
    map.insert("event".into(), Value::String(name.into()));
    let line = Value::Object(map);
    if name == "snapshot" { crate::view::relay_snapshot(&line) } else { send(&line) }
}

/// A failure the island can act on: a PROTOCOL.md error code (`reauth`,
/// `blocked`, `offline`, ...) and a message for the log.
#[derive(Debug)]
pub struct Failure {
    pub code: &'static str,
    pub message: String,
}

impl Failure {
    pub fn new(code: &'static str, message: impl Display) -> Self {
        Failure { code, message: message.to_string() }
    }
}

impl Display for Failure {
    fn fmt(&self, f: &mut std::fmt::Formatter<'_>) -> std::fmt::Result {
        write!(f, "{}: {}", self.code, self.message)
    }
}

impl std::error::Error for Failure {}

/// One request. Consuming it (`ok`, `fail`, `finish`) sends the reply, so
/// each request is answered exactly once.
pub struct Req {
    pub id: Value,
    pub cmd: String,
    pub args: Map<String, Value>,
}

/// A handler either takes the request (`Ok`) or hands it back untouched
/// (`Err`) for the next module to try.
pub type Handled = std::result::Result<(), Req>;

impl Req {
    pub fn parse(line: &str) -> Result<Req> {
        let value: Value = serde_json::from_str(line).context("request is not JSON")?;
        let Value::Object(mut args) = value else {
            return Err(anyhow!("request is not an object"));
        };
        let id = args.remove("id").unwrap_or(Value::Null);
        let cmd = match args.remove("cmd") {
            Some(Value::String(cmd)) => cmd,
            _ => return Err(anyhow!("request has no cmd")),
        };
        Ok(Req { id, cmd, args })
    }

    pub fn get(&self, key: &str) -> Option<&Value> {
        self.args.get(key).filter(|v| !v.is_null())
    }

    pub fn str(&self, key: &str) -> Result<String> {
        self.get(key)
            .and_then(Value::as_str)
            .map(str::to_owned)
            .ok_or_else(|| Failure::new("invalid", format!("missing string `{key}`")).into())
    }

    pub fn bool(&self, key: &str, default: bool) -> bool {
        self.get(key).and_then(Value::as_bool).unwrap_or(default)
    }

    pub fn i64(&self, key: &str) -> Result<i64> {
        self.get(key)
            .and_then(|v| v.as_i64().or_else(|| v.as_f64().map(|f| f as i64)))
            .ok_or_else(|| Failure::new("invalid", format!("missing number `{key}`")).into())
    }

    /// A write's reply goes through the derived view, like a snapshot.
    pub fn ok(self, result: Value) {
        let line = json!({ "id": self.id, "ok": true, "result": result });
        crate::view::relay_reply(&self, &line["result"], &line);
    }

    pub fn fail(self, code: &str, message: impl Display) {
        crate::view::forget(&self);
        send(&json!({ "id": self.id, "ok": false, "error": code, "message": message.to_string() }));
    }

    /// Replies with `result`; an error carrying a `Failure` keeps its code,
    /// anything else is `http` with anyhow's context chain on one line.
    pub fn finish(self, result: Result<Value>) {
        match result {
            Ok(value) => self.ok(value),
            Err(error) => match error.downcast_ref::<Failure>() {
                Some(failure) => {
                    let (code, message) = (failure.code, failure.message.clone());
                    self.fail(code, message)
                }
                None => self.fail("http", format!("{error:#}")),
            },
        }
    }

    /// Runs `work` on its own thread and replies with its result, so the
    /// reader never stalls on the network.
    pub fn spawn(self, work: impl FnOnce(&Req) -> Result<Value> + Send + 'static) {
        std::thread::spawn(move || {
            let result = work(&self);
            self.finish(result);
        });
    }
}
