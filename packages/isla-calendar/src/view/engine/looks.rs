//! The engine's looks at the clock: the agenda and the live meeting when they
//! changed, and when to look next.

use serde_json::{Value, json};

use super::{Emits, Engine};
use crate::view::agenda;
use crate::view::machine::{self, Meeting};

impl Engine {
    /// A look at the clock: the agenda and the live meeting, when changed.
    pub fn tick(&mut self, now: i64) -> Emits {
        let mut out = Vec::new();
        let agenda = agenda::at(&self.merged.items, &self.zone, now);
        if agenda != self.agenda {
            self.agenda = agenda;
            out.push(("agenda", self.agenda_json()));
        }
        out.extend(self.live(now));
        out
    }

    pub(super) fn agenda_json(&self) -> Value {
        json!({ "rev": self.rev, "today": self.agenda.today, "tomorrow": self.agenda.tomorrow, "next": self.agenda.next })
    }

    /// The machine run at `now` (it moves `act` on); `live` when its
    /// meeting or the meeting Join now would take changed. On a partial
    /// copy (Mirror::complete) a call whose event is missing is held, not
    /// ended, and nothing is kept.
    pub(super) fn live(&mut self, now: i64) -> Option<(&'static str, Value)> {
        self.today(now);
        let items = &self.merged.items;
        let complete = self.mirror.complete();
        let meeting = machine::want(items, &mut self.act, now, self.dnd, complete);
        let joinable = machine::candidates(items, &self.act, now).first().map(|e| e.key.clone());
        let live = json!({ "meeting": meeting.map(meeting_json), "joinable": joinable });
        self.persist();
        if self.live.as_ref() == Some(&live) {
            return None;
        }
        self.live = Some(live.clone());
        Some(("live", live))
    }

    /// When to look at the clock next: the machine's boundary, the joined
    /// call's end, the agenda's (the day turns at the latest), a switch's.
    pub fn deadline(&self, now: i64) -> i64 {
        let items = &self.merged.items;
        let times = [
            machine::next_boundary(items, &self.act, now),
            machine::call_end(items, &self.act, now),
            Some(agenda::boundary(items, &self.zone, now)),
            self.soon.filter(|&t| t > now),
        ];
        times.into_iter().flatten().fold(i64::MAX, i64::min)
    }
}

fn meeting_json(m: Meeting) -> Value {
    json!({
        "event": m.event,
        "phase": m.phase,
        "options": m.options,
        "joinedAt": m.joined_at,
        "endedAt": m.ended_at,
        "switchTo": m.switch_to.map(|(event, at)| json!({ "event": event, "at": at })),
    })
}
