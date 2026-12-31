//! The kinds a watch asks for, and parsing a `watch` request.

use std::time::Duration;

use serde_json::Value;

use crate::proto::Req;

const DEFAULT_INTERVAL: f64 = 2000.0;

/// A set of the kinds a watch asks for.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Kinds(pub(super) u16);

impl Kinds {
    pub const CPU: Kinds = Kinds(1);
    pub const MEMORY: Kinds = Kinds(2);
    pub const DISKS: Kinds = Kinds(4);
    pub const NETWORK: Kinds = Kinds(8);
    pub const GPU: Kinds = Kinds(16);
    pub const SENSORS: Kinds = Kinds(32);
    pub const LOAD: Kinds = Kinds(64);
    pub const PROCESSES: Kinds = Kinds(128);
    pub const PROCESS_TABLE: Kinds = Kinds(256);
    /// The kinds one `/proc` pass answers.
    pub const ANY_PROCESSES: Kinds = Kinds(128 | 256);
    const NAMES: [(&str, Kinds); 9] = [
        ("cpu", Kinds::CPU),
        ("memory", Kinds::MEMORY),
        ("disks", Kinds::DISKS),
        ("network", Kinds::NETWORK),
        ("gpu", Kinds::GPU),
        ("sensors", Kinds::SENSORS),
        ("load", Kinds::LOAD),
        ("processes", Kinds::PROCESSES),
        ("processTable", Kinds::PROCESS_TABLE),
    ];

    pub fn has(self, kind: Kinds) -> bool {
        self.0 & kind.0 != 0
    }

    pub fn with(self, kind: Kinds) -> Kinds {
        Kinds(self.0 | kind.0)
    }

    pub fn without(self, kind: Kinds) -> Kinds {
        Kinds(self.0 & !kind.0)
    }

    /// A non-empty array of known kind names; None for anything else.
    pub fn parse(value: Option<&Value>) -> Option<Kinds> {
        let list = value?.as_array().filter(|list| !list.is_empty())?;
        list.iter().try_fold(Kinds::default(), |kinds, name| {
            let name = name.as_str()?;
            let (_, kind) = Kinds::NAMES.iter().find(|(known, _)| *known == name)?;
            Some(kinds.with(*kind))
        })
    }
}

/// What a `watch` asks for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Watch {
    pub kinds: Kinds,
    pub interval: Duration,
}

/// `watch {kinds, interval}`: the interval clamped to 500..10000 ms, 2000
/// when missing.
pub fn parse_watch(req: &Req) -> Result<Watch, &'static str> {
    let kinds = Kinds::parse(req.get("kinds")).ok_or("kinds must be a non-empty list of known kinds")?;
    let ms = match req.get("interval") {
        None => DEFAULT_INTERVAL,
        Some(value) => value.as_f64().ok_or("interval must be a number")?,
    };
    let interval = Duration::from_millis(ms.clamp(500.0, 10_000.0) as u64);
    Ok(Watch { kinds, interval })
}
