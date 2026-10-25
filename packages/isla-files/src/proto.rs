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

    /// Sends `reply[key]`'s items ahead of the reply, `page` per
    /// `{"id", "part": [...]}` line, and returns the reply holding the
    /// last `page` or fewer, so no line carries more than `page` items
    /// (PROTOCOL.md, "Parts"). A `page` of 0 sends the reply whole.
    pub fn send_parts(&self, mut reply: Value, key: &str, page: usize) -> Value {
        let Some(Value::Array(items)) = reply.get_mut(key) else { return reply };
        let (parts, rest) = split_parts(std::mem::take(items), page);
        for part in parts {
            send(&serde_json::json!({ "id": self.id, "part": part }));
        }
        reply[key] = Value::Array(rest);
        reply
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

/// `items` cut into whole pages of `page` and the rest after them, which
/// holds the last 1 to `page` items (all of them when they fit in one page
/// or `page` is 0).
fn split_parts(items: Vec<Value>, page: usize) -> (Vec<Vec<Value>>, Vec<Value>) {
    if page == 0 || items.len() <= page {
        return (Vec::new(), items);
    }
    let count = (items.len() - 1) / page;
    let mut rest = items.into_iter();
    let parts = (0..count).map(|_| rest.by_ref().take(page).collect()).collect();
    (parts, rest.collect())
}

#[cfg(test)]
mod tests {
    use super::split_parts;
    use serde_json::{Value, json};

    fn items(n: usize) -> Vec<Value> {
        (0..n).map(|i| json!(i)).collect()
    }

    /// The parts then the rest are the items in order, every part a whole
    /// page and the rest never empty unless there were no items.
    #[test]
    fn parts_then_rest_are_the_items_in_order() {
        for (n, page, parts, rest) in
            [(0, 3, 0, 0), (2, 3, 0, 2), (3, 3, 0, 3), (4, 3, 1, 1), (6, 3, 1, 3), (7, 3, 2, 1)]
        {
            let (got, last) = split_parts(items(n), page);
            assert_eq!((got.len(), last.len()), (parts, rest), "{n} items, page {page}");
            assert!(got.iter().all(|p| p.len() == page));
            let joined: Vec<Value> = got.into_iter().flatten().chain(last).collect();
            assert_eq!(joined, items(n));
        }
    }

    #[test]
    fn a_page_of_zero_sends_the_reply_whole() {
        let (parts, rest) = split_parts(items(5), 0);
        assert!(parts.is_empty());
        assert_eq!(rest.len(), 5);
    }
}
