//! The sandbox's monitor on one bus: the fake one, with the knobs and the call
//! log it shares with the fake ddcutil (docs/sandbox.md).

use std::env;
use std::fs::{self, OpenOptions};
use std::io::Write;
use std::path::PathBuf;
use std::time::{Duration, SystemTime, UNIX_EPOCH};

use serde_json::Value;

use super::controls::Fail;
use super::fake::FakeMonitor;
use super::session::{Action, Session};
use super::table;

pub struct Desk {
    bus: u64,
    monitor: FakeMonitor,
    dir: PathBuf,
}

/// The starting brightness of `bus` in "4:72 6:64".
fn level(levels: &str, bus: u64) -> Option<u16> {
    let mut pairs = levels.split_whitespace().filter_map(|pair| pair.split_once(':'));
    pairs.find(|(at, _)| at.parse() == Ok(bus)).and_then(|(_, level)| level.parse().ok())
}

impl Desk {
    pub fn new(bus: u64) -> Desk {
        let mut monitor = FakeMonitor::new();
        let start = level(&env::var("ISLA_FAKE_MONITOR_LEVELS").unwrap_or_default(), bus);
        if let (Some(start), Some(brightness)) = (start, monitor.codes.get_mut(&[0x10][..])) {
            brightness.value = start;
        }
        let dir = env::var("ISLA_FAKE_DDCUTIL_DIR").map(PathBuf::from).unwrap_or_else(|_| {
            PathBuf::from(env::var("XDG_RUNTIME_DIR").unwrap_or_else(|_| "/tmp".into()))
                .join("isla-fake-ddcutil")
        });
        Desk { bus, monitor, dir }
    }

    /// A knob: its file in the directory, else its environment variable.
    fn knob(&self, name: &str) -> String {
        let variable = format!("ISLA_FAKE_DDCUTIL_{}", name.to_uppercase());
        let text = fs::read_to_string(self.dir.join(name)).ok();
        text.or_else(|| env::var(variable).ok()).unwrap_or_default().trim().to_string()
    }

    fn log(&self, line: &str) {
        let at = SystemTime::now().duration_since(UNIX_EPOCH).unwrap_or_default().as_millis();
        let log = OpenOptions::new().create(true).append(true).open(self.dir.join("calls.log"));
        if let Ok(mut log) = log {
            // One write, so two buses' lines never interleave.
            let _ = log.write_all(format!("{at} isla-system {line} bus={}\n", self.bus).as_bytes());
        }
    }

    fn set_knobs(&mut self) {
        let bus = self.bus.to_string();
        self.monitor.basic = self.knob("basic").split_whitespace().any(|at| at == bus);
        let refused = self.knob("refuse");
        let codes = refused.split_whitespace().filter_map(table::find);
        self.monitor.refused = codes.map(|control| control.code.to_vec()).collect();
    }

    /// One request, holding the bus's lock as a real one would the bus.
    pub fn run(&mut self, session: &mut Session, action: &Action) -> Result<Vec<Value>, Fail> {
        let _ = fs::create_dir_all(&self.dir);
        self.set_knobs();
        let call = match action {
            Action::Read(None) => "read all".to_string(),
            Action::Read(Some(control)) => format!("read {}", control.id),
            Action::Write(control, value) => format!("set {} {value}", control.id),
        };
        self.log(&format!("start {call}"));
        let lock = self.dir.join(format!("lock-{}", self.bus));
        let held = fs::create_dir(&lock).is_ok();
        if !held {
            self.log("OVERLAP");
        }
        let delay = self.knob("delay").parse().unwrap_or(0.0_f64).clamp(0.0, 30.0);
        std::thread::sleep(Duration::from_secs_f64(delay));
        let done = session.run(&mut self.monitor, true, action);
        if held {
            let _ = fs::remove_dir(lock);
        }
        self.log(&format!("end {call}"));
        done
    }
}
