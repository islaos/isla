//! The state machine's tests: the lock, idle, sleep and inhibit paths.

use super::Action::*;
use super::Event::*;
use super::Listener::{Lock as LockIdle, Monitors};
use super::*;

fn machine(before_sleep: bool, apps: bool) -> Machine {
    Machine::new(Settings { lock_before_sleep: before_sleep, apps_keep_awake: apps, ..Settings::default() })
}

#[test]
fn logind_lock_runs_the_locker() {
    assert_eq!(machine(true, true).handle(Lock), [RunLocker]);
}

#[test]
fn idle_lock_and_monitors_off_then_on_at_activity() {
    let mut m = machine(true, true);
    assert_eq!(m.handle(Idled(Monitors)), [MonitorsOff]);
    assert_eq!(m.handle(Idled(LockIdle)), [LockSession]);
    assert_eq!(m.handle(Resumed(Monitors)), [MonitorsOn]);
    assert!(m.handle(Resumed(LockIdle)).is_empty());
    assert!(m.handle(Resumed(Monitors)).is_empty(), "no second on");
    assert_eq!(m.handle(Idled(Monitors)), [MonitorsOff], "armed again");
}

#[test]
fn sleep_holds_then_locks_and_releases_when_the_lock_is_up() {
    let mut m = machine(true, true);
    assert_eq!(m.start(), [HoldSleep]);
    assert_eq!(m.handle(Sleep(true)), [LockSession]);
    assert_eq!(m.handle(Locked(true)), [ReleaseSleep]);
    assert_eq!(m.handle(Sleep(false)), [MonitorsOn, HoldSleep]);
    assert!(m.handle(Locked(true)).is_empty(), "awake: nothing to release");
}

#[test]
fn sleep_while_already_locked_releases_at_once() {
    let mut m = machine(true, true);
    m.handle(Locked(true));
    assert_eq!(m.handle(Sleep(true)), [LockSession, ReleaseSleep]);
}

#[test]
fn lock_before_sleep_off_holds_and_locks_nothing() {
    let mut m = machine(false, true);
    assert!(m.start().is_empty());
    assert!(m.handle(Sleep(true)).is_empty());
    assert!(m.handle(Locked(true)).is_empty());
    assert_eq!(m.handle(Sleep(false)), [MonitorsOn]);
}

#[test]
fn dbus_inhibit_holds_idle_back_and_runs_it_when_it_ends() {
    let mut m = machine(true, true);
    m.handle(DbusInhibit(true));
    assert!(m.handle(Idled(LockIdle)).is_empty());
    assert!(m.handle(Idled(Monitors)).is_empty());
    assert_eq!(m.handle(DbusInhibit(false)), [LockSession, MonitorsOff]);
}

#[test]
fn an_inhibit_over_before_idle_runs_nothing() {
    let mut m = machine(true, true);
    m.handle(SystemdInhibit(true));
    assert!(m.handle(Idled(LockIdle)).is_empty());
    m.handle(Resumed(LockIdle));
    assert!(m.handle(SystemdInhibit(false)).is_empty());
}

#[test]
fn apps_keep_awake_off_ignores_dbus_but_not_systemd() {
    let mut m = machine(true, false);
    m.handle(DbusInhibit(true));
    assert_eq!(m.handle(Idled(LockIdle)), [LockSession]);
    m.handle(Resumed(LockIdle));
    m.handle(SystemdInhibit(true));
    assert!(m.handle(Idled(LockIdle)).is_empty());
}

#[test]
fn two_inhibitors_hold_until_both_end() {
    let mut m = machine(true, true);
    m.handle(DbusInhibit(true));
    m.handle(SystemdInhibit(true));
    m.handle(Idled(LockIdle));
    assert!(m.handle(DbusInhibit(false)).is_empty());
    assert_eq!(m.handle(SystemdInhibit(false)), [LockSession]);
}
