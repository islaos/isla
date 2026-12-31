//! A control as the island gets it, and whether a requested value fits it.

use serde_json::{Value, json};

#[derive(Clone, Debug, PartialEq)]
pub enum Kind {
    Toggle(bool),
    Range { value: i64, min: i64, max: i64, step: i64 },
    Choice { value: String, choices: Vec<String> },
    Bands { values: Vec<i64>, min: i64, max: i64, labels: Vec<String> },
}

#[derive(Clone, Debug, PartialEq)]
pub struct Control {
    pub id: &'static str,
    pub kind: Kind,
    pub blocked_by: Option<&'static str>,
}

impl Control {
    pub fn new(id: &'static str, kind: Kind) -> Control {
        Control { id, kind, blocked_by: None }
    }

    pub fn range(id: &'static str, value: i64, min: i64, max: i64) -> Control {
        Control::new(id, Kind::Range { value, min, max, step: 1 })
    }

    pub fn to_json(&self) -> Value {
        let mut out = match &self.kind {
            Kind::Toggle(value) => json!({ "kind": "toggle", "value": value }),
            Kind::Range { value, min, max, step } => {
                json!({ "kind": "range", "value": value, "min": min, "max": max, "step": step })
            }
            Kind::Choice { value, choices } => {
                json!({ "kind": "choice", "value": value, "choices": choices })
            }
            Kind::Bands { values, min, max, labels } => {
                json!({ "kind": "bands", "values": values, "min": min, "max": max, "labels": labels })
            }
        };
        out["id"] = json!(self.id);
        if let Some(blocker) = self.blocked_by {
            out["blockedBy"] = json!(blocker);
        }
        out
    }

    /// Whether `value` is one this control can take.
    pub fn accepts(&self, value: &Value) -> bool {
        match &self.kind {
            Kind::Toggle(_) => value.is_boolean(),
            Kind::Range { min, max, .. } => value.as_i64().is_some_and(|v| (*min..=*max).contains(&v)),
            Kind::Choice { choices, .. } => value.as_str().is_some_and(|v| choices.iter().any(|c| c == v)),
            Kind::Bands { values, min, max, .. } => value.as_array().is_some_and(|list| {
                list.len() == values.len()
                    && list.iter().all(|v| v.as_i64().is_some_and(|v| (*min..=*max).contains(&v)))
            }),
        }
    }
}
