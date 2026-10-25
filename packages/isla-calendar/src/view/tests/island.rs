//! The parity timeline: the new LiveCalendar's side of each action (the
//! `live` ops it sends), the helper looking at the clock only at its
//! deadlines, and its `live` events against the old JS's transitions.

use std::collections::VecDeque;

use serde_json::{Value, json};

use super::super::engine::{Emits, Engine};
use super::parity::{key_of, load};
use crate::proto::Req;

fn id_of(key: &str) -> String {
    key.rsplit('\n').next().unwrap().to_owned()
}

pub struct Island<'a> {
    case: &'a Value,
    engine: Engine,
    raws: Vec<Value>,
    live: Value,
    out: Vec<Value>,
}

impl<'a> Island<'a> {
    pub fn new(case: &'a Value, engine: Engine, raws: Vec<Value>) -> Island<'a> {
        Island { case, engine, raws, live: Value::Null, out: Vec::new() }
    }

    fn take(&mut self, emits: Emits, now: i64) {
        for (name, fields) in emits {
            if name == "live" {
                self.live = fields.clone();
                self.out.push(json!({ "at": now, "state": fields }));
            }
        }
    }

    fn send(&mut self, op: Value, now: i64) {
        let mut args = op;
        args["cmd"] = json!("live");
        if self.engine.act(&Req::parse(&args.to_string()).unwrap(), now).unwrap() {
            let emits = self.engine.tick(now);
            self.take(emits, now);
        }
    }

    fn join(&mut self, id: &str, now: i64) {
        self.send(json!({ "op": "joined", "event": id, "at": now }), now);
    }

    fn act(&mut self, o: &Value, now: i64) {
        let id = o["id"].as_str().unwrap_or_default().to_owned();
        let until = now + o["minutes"].as_i64().unwrap_or(0) * 60_000;
        match o["op"].as_str().unwrap() {
            "join" => self.join(&id, now),
            "snooze" => self.send(json!({ "op": "fold", "event": id, "until": until }), now),
            "late" if self.engine.items().iter().any(|e| e.id == id) => {
                self.send(json!({ "op": "fold", "event": id, "until": until }), now)
            }
            "late" => {}
            "decline" | "dismiss" => self.send(json!({ "op": o["op"], "event": id }), now),
            "leave" => self.send(json!({ "op": "leave", "at": now }), now),
            "switch" => self.switch(&id, now),
            "dnd" => {
                self.engine.dnd = o["on"].as_bool().unwrap();
                let emits = self.engine.tick(now);
                self.take(emits, now);
            }
            "data" => self.flip(o["flip"].as_u64().unwrap() as usize, now),
            "joinNow" => self.join_now(now),
            "choose" => self.choose(o["pick"].as_str().unwrap(), now),
            other => panic!("unknown op {other}"),
        }
    }

    fn switch(&mut self, id: &str, now: i64) {
        self.send(json!({ "op": "switch" }), now);
        self.join(id, now);
    }

    fn flip(&mut self, i: usize, now: i64) {
        let declined = self.raws[i]["myResponse"] == "declined";
        self.raws[i]["myResponse"] = json!(if declined { "accepted" } else { "declined" });
        let raws = self.raws.clone();
        load(&mut self.engine, &raws);
        let emits = self.engine.rebuild(now);
        self.take(emits, now);
    }

    fn join_now(&mut self, now: i64) {
        let m = self.live["meeting"].clone();
        if m["phase"] == "call" {
            if let Some(to) = m["switchTo"]["event"].as_str() {
                self.switch(&id_of(to), now);
            }
        } else if !m.is_null() && m["phase"] != "ended" {
            self.join(&id_of(m["event"].as_str().unwrap()), now);
        } else if let Some(next) = self.live["joinable"].as_str() {
            self.join(&id_of(next), now);
        }
    }

    fn choose(&mut self, pick: &str, now: i64) {
        let options = &self.live["meeting"]["options"];
        let (Some(a), Some(b)) = (options[0].as_str(), options[1].as_str()) else { return };
        let (a, b) = (id_of(a), id_of(b));
        let pick = match pick {
            "a" => a.clone(),
            "b" => b.clone(),
            other => other.to_owned(),
        };
        self.send(json!({ "op": "choose", "a": a, "b": b, "pick": pick }), now);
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
