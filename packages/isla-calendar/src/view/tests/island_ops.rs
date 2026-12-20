//! The Island's ops: what each timeline action sends the helper or changes in its data.

use serde_json::{Value, json};

use super::island::{Island, id_of};
use super::packed::load;
use crate::proto::Req;

impl Island<'_> {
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

    pub(super) fn act(&mut self, o: &Value, now: i64) {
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
}
