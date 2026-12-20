//! The parity timeline: the new LiveCalendar's side of each action (the
//! `live` ops it sends), the helper looking at the clock only at its
//! deadlines, and its `live` events against the old JS's transitions.

use std::collections::VecDeque;

use serde_json::{Value, json};

use super::super::engine::{Emits, Engine};
use super::packed::key_of;

pub(super) fn id_of(key: &str) -> String {
    key.rsplit('\n').next().unwrap().to_owned()
}

pub struct Island<'a> {
    pub(super) case: &'a Value,
    pub(super) engine: Engine,
    pub(super) raws: Vec<Value>,
    pub(super) live: Value,
    pub(super) out: Vec<Value>,
}

impl<'a> Island<'a> {
    pub fn new(case: &'a Value, engine: Engine, raws: Vec<Value>) -> Island<'a> {
        Island { case, engine, raws, live: Value::Null, out: Vec::new() }
    }

    pub(super) fn take(&mut self, emits: Emits, now: i64) {
        for (name, fields) in emits {
            if name == "live" {
                self.live = fields.clone();
                self.out.push(json!({ "at": now, "state": fields }));
            }
        }
    }

    /// A recorded transition, [at, meeting, joinable] with event indices,
    /// as the helper's `live` event.
    fn expected(&self, t: &Value) -> Value {
        let events = self.case["events"].as_array().unwrap();
        let key = |i: &Value| i.as_u64().map(|i| key_of(&events[i as usize]));
        let m = &t[1];
        let meeting = (!m.is_null()).then(|| {
            json!({
                "event": key(&m[0]), "phase": m[1],
                "options": m[2].as_array().map(|o| o.iter().map(&key).collect::<Vec<_>>()),
                "joinedAt": m[3], "endedAt": m[4],
                "switchTo": m[5].as_array().map(|s| json!({ "event": key(&s[0]), "at": s[1] })),
            })
        });
        json!({ "at": t[0], "state": { "meeting": meeting, "joinable": key(&t[2]) } })
    }

    /// The timeline: at a moment with both a deadline and an action, the
    /// look comes first, like the old timers.
    pub fn replay(mut self, first: Emits) {
        let sim = &self.case["sim"];
        let (from, to) = (sim["from"].as_i64().unwrap(), sim["to"].as_i64().unwrap());
        self.take(first, from);
        let mut ops: VecDeque<&Value> = sim["ops"].as_array().unwrap().iter().collect();
        let mut now = from;
        loop {
            let deadline = self.engine.deadline(now);
            let at = ops.front().map_or(i64::MAX, |o| o["at"].as_i64().unwrap());
            let t = deadline.min(at);
            if t > to {
                break;
            }
            now = t;
            if t == deadline {
                let emits = self.engine.tick(now);
                self.take(emits, now);
            } else {
                let o = ops.pop_front().unwrap();
                self.act(o, now);
            }
        }
        let want: Vec<Value> =
            self.case["expect"]["live"].as_array().unwrap().iter().map(|t| self.expected(t)).collect();
        for (i, (got, want)) in self.out.iter().zip(&want).enumerate() {
            assert_eq!(got, want, "{}: live transition {i}", self.case["name"]);
        }
        assert_eq!(self.out.len(), want.len(), "{}: live transitions", self.case["name"]);
    }
}
