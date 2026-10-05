//! The wire: one JSON object per line on stdout, shared by every thread.
//! See PROTOCOL.md.

use std::fmt::Display;
use std::io::Write;
use std::sync::atomic::{AtomicU64, Ordering};

use anyhow::{Context, Result, anyhow};
use serde_json::{Map, Value};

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

/// `{"event": name, ...fields}`; `fields` must be an object (or null).
pub fn event(name: &str, fields: Value) {
    let mut map = match fields {
        Value::Object(map) => map,
        _ => Map::new(),
    };
    map.insert("event".into(), Value::String(name.into()));
    send(&Value::Object(map));
}

/// Ids for jobs, searches and scan sessions; unique for the process.
pub fn next_id() -> u64 {
    static NEXT: AtomicU64 = AtomicU64::new(1);
    NEXT.fetch_add(1, Ordering::Relaxed)
}

/// One request. Consuming it (`ok`, `err`, `finish`) sends the reply, so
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
        self.opt_str(key).ok_or_else(|| anyhow!("missing string `{key}`"))
    }

    pub fn opt_str(&self, key: &str) -> Option<String> {
        self.get(key).and_then(Value::as_str).map(str::to_owned)
    }

    pub fn str_or(&self, key: &str, default: &str) -> String {
        self.opt_str(key).unwrap_or_else(|| default.to_owned())
    }

    pub fn bool(&self, key: &str, default: bool) -> bool {
        self.get(key).and_then(Value::as_bool).unwrap_or(default)
    }

    pub fn u64(&self, key: &str, default: u64) -> u64 {
        self.get(key)
            .and_then(|v| v.as_u64().or_else(|| v.as_f64().map(|f| f.max(0.0) as u64)))
            .unwrap_or(default)
    }

    pub fn strs(&self, key: &str) -> Result<Vec<String>> {
        let list = self.get(key).and_then(Value::as_array).ok_or_else(|| anyhow!("missing list `{key}`"))?;
        list.iter()
            .map(|v| v.as_str().map(str::to_owned).ok_or_else(|| anyhow!("`{key}` holds a non-string")))
            .collect()
    }

    pub fn ok(self, result: Value) {
        send(&serde_json::json!({ "id": self.id, "ok": true, "result": result }));
    }

    pub fn err(self, error: impl Display) {
        send(&serde_json::json!({ "id": self.id, "ok": false, "error": error.to_string() }));
    }

    pub fn finish(self, result: Result<Value>) {
        match result {
            Ok(value) => self.ok(value),
            // `{:#}` keeps anyhow's context chain on one line.
            Err(error) => self.err(format!("{error:#}")),
        }
    }

    /// Runs `work` on its own thread and replies with its result. Anything
    /// slower than a few milliseconds goes through here so the reader
    /// never stalls.
    pub fn spawn(self, work: impl FnOnce(&Req) -> Result<Value> + Send + 'static) {
        std::thread::spawn(move || {
            let result = work(&self);
            self.finish(result);
        });
    }
}
