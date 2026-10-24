//! The wire: one JSON object per line on stdout, shared by every thread.
//! See PROTOCOL.md.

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

/// `{"event": name, ...fields}`; `fields` must be an object (or null).
pub fn event(name: &str, fields: Value) {
    let mut map = match fields {
        Value::Object(map) => map,
        _ => Map::new(),
    };
    map.insert("event".into(), Value::String(name.into()));
    send(&Value::Object(map));
}

/// A D-Bus service's own words for a refusal, else zbus's.
pub fn bus_message(error: &zbus::Error) -> String {
    match error {
        zbus::Error::MethodError(_, Some(detail), _) => detail.clone(),
        other => other.to_string(),
    }
}

/// One request. Consuming it (`ok`, `fail`) sends the reply, so each
/// request is answered exactly once.
pub struct Req {
    pub id: Value,
    pub cmd: String,
    pub args: Map<String, Value>,
}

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

    pub fn str(&self, key: &str) -> Option<&str> {
        self.get(key).and_then(Value::as_str)
    }

    pub fn bool(&self, key: &str) -> Option<bool> {
        self.get(key).and_then(Value::as_bool)
    }

    pub fn u64(&self, key: &str) -> Option<u64> {
        self.get(key).and_then(Value::as_u64)
    }

    pub fn ok(self, result: Value) {
        send(&json!({ "id": self.id, "ok": true, "result": result }));
    }

    /// A PROTOCOL.md error code and a message for the log. Neither may
    /// carry a code or a PIN.
    pub fn fail(self, code: &str, message: &str) {
        send(&json!({ "id": self.id, "ok": false, "error": code, "message": message }));
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_a_request_and_its_args() {
        let req = Req::parse(r#"{"id":7,"cmd":"answer","request":3,"accept":true}"#).unwrap();
        assert_eq!(req.id, json!(7));
        assert_eq!(req.cmd, "answer");
        assert_eq!(req.u64("request"), Some(3));
        assert_eq!(req.bool("accept"), Some(true));
        assert_eq!(req.str("pin"), None);
    }

    #[test]
    fn refuses_lines_without_a_command() {
        assert!(Req::parse(r#"{"id":1}"#).is_err());
        assert!(Req::parse("[1]").is_err());
        assert!(Req::parse("nope").is_err());
    }
}
