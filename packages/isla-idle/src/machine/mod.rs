//! The idle state machine, with no I/O: events in (logind, the compositor,
//! the inhibitors), actions out. What hypridle did, with its options:
//!
//! - logind's Lock runs the locker; the Lock after listener asks logind to
//!   lock, so every lock goes through logind.
//! - Lock before sleep: a delay inhibitor is held while awake; on
//!   PrepareForSleep(true) the session is locked and the inhibitor is
//!   released once the lock reports itself up (LockedHint). Off, none of
//!   it. On wake the monitors come back (always) and the inhibitor again.
//! - Turn off monitors after: off when idle, on at the first input.
//! - D-Bus (when Apps can keep the screen awake is on) and systemd idle
//!   inhibitors hold the listeners back: an idle that fires meanwhile
//!   waits, and runs when the inhibitor ends if the user is still idle.
//!   Wayland's inhibitors are the compositor's (see wayland.rs).

use crate::config::Settings;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Listener {
    Lock,
    Monitors,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Event {
    /// logind's Lock signal on the session.
    Lock,
    Sleep(bool),
    /// The session's LockedHint.
    Locked(bool),
    Idled(Listener),
    Resumed(Listener),
    /// Some app holds an org.freedesktop.ScreenSaver inhibit.
    DbusInhibit(bool),
    /// logind's BlockInhibited has "idle".
    SystemdInhibit(bool),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Action {
    RunLocker,
    LockSession,
    HoldSleep,
    ReleaseSleep,
    MonitorsOff,
    MonitorsOn,
}

pub struct Machine {
    cfg: Settings,
    locked: bool,
    sleeping: bool,
    dbus: bool,
    systemd: bool,
    /// Per listener: the compositor says idle / its action ran.
    idle: [bool; 2],
    fired: [bool; 2],
}

impl Machine {
    pub fn new(cfg: Settings) -> Machine {
        Machine {
            cfg,
            locked: false,
            sleeping: false,
            dbus: false,
            systemd: false,
            idle: [false; 2],
            fired: [false; 2],
        }
    }

    pub fn start(&self) -> Vec<Action> {
        if self.cfg.lock_before_sleep { vec![Action::HoldSleep] } else { vec![] }
    }

    fn inhibited(&self) -> bool {
        (self.dbus && self.cfg.apps_keep_awake) || self.systemd
    }

    fn fire(&mut self, l: Listener, out: &mut Vec<Action>) {
        self.fired[l as usize] = true;
        out.push(if l == Listener::Lock { Action::LockSession } else { Action::MonitorsOff });
    }

    fn fire_pending(&mut self, out: &mut Vec<Action>) {
        for l in [Listener::Lock, Listener::Monitors] {
            if self.idle[l as usize] && !self.fired[l as usize] {
                self.fire(l, out);
            }
        }
    }

    fn sleep(&mut self, start: bool, out: &mut Vec<Action>) {
        self.sleeping = start;
        if start && self.cfg.lock_before_sleep {
            out.push(Action::LockSession);
            if self.locked {
                out.push(Action::ReleaseSleep);
            }
        } else if !start {
            out.push(Action::MonitorsOn);
            if self.cfg.lock_before_sleep {
                out.push(Action::HoldSleep);
            }
        }
    }

    pub fn handle(&mut self, event: Event) -> Vec<Action> {
        let mut out = Vec::new();
        let was = self.inhibited();
        match event {
            Event::Lock => out.push(Action::RunLocker),
            Event::Sleep(start) => self.sleep(start, &mut out),
            Event::Locked(locked) => {
                self.locked = locked;
                if locked && self.sleeping && self.cfg.lock_before_sleep {
                    out.push(Action::ReleaseSleep);
                }
            }
            Event::Idled(l) => {
                self.idle[l as usize] = true;
                if !self.inhibited() && !self.fired[l as usize] {
                    self.fire(l, &mut out);
                }
            }
            Event::Resumed(l) => {
                self.idle[l as usize] = false;
                if std::mem::take(&mut self.fired[l as usize]) && l == Listener::Monitors {
                    out.push(Action::MonitorsOn);
                }
            }
            Event::DbusInhibit(on) => self.dbus = on,
            Event::SystemdInhibit(on) => self.systemd = on,
        }
        if was && !self.inhibited() {
            self.fire_pending(&mut out);
        }
        out
    }
}

#[cfg(test)]
mod tests;
