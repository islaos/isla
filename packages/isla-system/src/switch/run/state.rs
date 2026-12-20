//! The switch's state, phase and the `switch` event's fields.

use serde_json::{Value, json};

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum State {
    Idle,
    Running,
    Done,
    Failed,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Phase {
    Evaluating,
    Building,
    Downloading,
    Activating,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Kind {
    Builds,
    Downloads,
}

/// The event's fields: what the emitter compares and sends.
#[derive(Clone, Debug, PartialEq, Eq)]
pub struct Snapshot {
    pub state: State,
    pub phase: Phase,
    pub done: u64,
    pub expected: u64,
    pub error: String,
    /// The end marker's status (an unmarked run: 0, or 1 after an error).
    pub status: i64,
}

impl Snapshot {
    pub fn to_json(&self) -> Value {
        let state = match self.state {
            State::Idle => "idle",
            State::Running => "running",
            State::Done => "done",
            State::Failed => "failed",
        };
        let phase = match self.phase {
            Phase::Evaluating => "evaluating",
            Phase::Building => "building",
            Phase::Downloading => "downloading",
            Phase::Activating => "activating",
        };
        json!({ "state": state, "phase": phase, "done": self.done, "expected": self.expected, "error": self.error, "status": self.status })
    }
}
