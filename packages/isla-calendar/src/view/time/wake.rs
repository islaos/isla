//! The boundary thread's wait: a wall clock timer (CLOCK_REALTIME,
//! absolute, cancelled when the clock is set), so a deadline passed during
//! a suspend fires at the resume and a clock jump wakes it, plus an
//! eventfd any thread rings (a request, logind's resume).

use std::os::fd::OwnedFd;

use rustix::event::{EventfdFlags, PollFd, PollFlags, eventfd, poll};
use rustix::time::{
    Itimerspec, TimerfdClockId, TimerfdFlags, TimerfdTimerFlags, Timespec, timerfd_create, timerfd_settime,
};

pub struct Waker {
    timer: OwnedFd,
    bell: OwnedFd,
}

/// Why `wait_until` returned.
#[derive(Debug, PartialEq)]
pub enum Woke {
    /// The deadline passed, or the wall clock was set (a jump).
    Time,
    /// Rung.
    Bell,
}

impl Waker {
    pub fn new() -> rustix::io::Result<Waker> {
        let flags = TimerfdFlags::CLOEXEC | TimerfdFlags::NONBLOCK;
        let timer = timerfd_create(TimerfdClockId::Realtime, flags)?;
        let bell = eventfd(0, EventfdFlags::CLOEXEC | EventfdFlags::NONBLOCK)?;
        Ok(Waker { timer, bell })
    }

    pub fn ring(&self) {
        // A full counter already wakes the waiter; nothing to report.
        let _ = rustix::io::write(&self.bell, &1u64.to_ne_bytes());
    }

    /// Waits until the wall clock reaches `wall_ms` (Unix ms), the clock is
    /// set, or the bell rings.
    pub fn wait_until(&self, wall_ms: i64) -> Woke {
        let at = Timespec { tv_sec: wall_ms.div_euclid(1000), tv_nsec: wall_ms.rem_euclid(1000) * 1_000_000 };
        let spec = Itimerspec { it_interval: Timespec { tv_sec: 0, tv_nsec: 0 }, it_value: at };
        let flags = TimerfdTimerFlags::ABSTIME | TimerfdTimerFlags::CANCEL_ON_SET;
        if let Err(error) = timerfd_settime(&self.timer, flags, &spec) {
            eprintln!("isla-calendar: timerfd: {error}");
            std::thread::sleep(std::time::Duration::from_secs(1));
            return Woke::Time;
        }
        let mut fds = [PollFd::new(&self.timer, PollFlags::IN), PollFd::new(&self.bell, PollFlags::IN)];
        while let Err(rustix::io::Errno::INTR) = poll(&mut fds, None) {}
        let rung = !fds[1].revents().is_empty();
        let mut count = [0u8; 8];
        // Reading resets them: the timer's count, or ECANCELED after a set.
        let _ = rustix::io::read(&self.timer, &mut count);
        let _ = rustix::io::read(&self.bell, &mut count);
        if rung { Woke::Bell } else { Woke::Time }
    }
}
