//! What the user set through Isla, kept in
//! `$XDG_STATE_HOME/isla/peripherals.json` and applied again when a device
//! comes back.

use std::path::{Path, PathBuf};

use serde_json::{Map, Value};

use crate::sandbox;

/// Never remembered: a microphone must not mute or open by itself.
const FORGOTTEN: &str = "micMute";

#[derive(Default)]
pub struct Store {
    /// None keeps everything in memory.
    path: Option<PathBuf>,
    devices: Map<String, Value>,
}

/// `$XDG_STATE_HOME`, else `$HOME/.local/state`; inside a sandbox only one
/// under it.
pub fn default_path() -> Option<PathBuf> {
    let absolute = |name| std::env::var(name).ok().map(PathBuf::from).filter(|p| p.is_absolute());
    let state =
        absolute("XDG_STATE_HOME").or_else(|| absolute("HOME").map(|home| home.join(".local/state")))?;
    Some(state.join("isla/peripherals.json")).filter(|path| sandbox::path_allowed(path))
}

impl Store {
    pub fn load(path: Option<PathBuf>) -> Store {
        let read = path.as_deref().and_then(|p| std::fs::read(p).ok());
        let devices = read.and_then(|bytes| serde_json::from_slice(&bytes).ok()).unwrap_or_default();
        Store { path, devices }
    }

    pub fn is_empty(&self) -> bool {
        self.devices.is_empty()
    }

    pub fn get(&self, device: &str, control: &str) -> Option<&Value> {
        self.devices.get(device)?.get(control)
    }

    pub fn set(&mut self, device: &str, control: &str, value: Value) {
        if control == FORGOTTEN {
            return;
        }
        let entry = self.devices.entry(device).or_insert_with(|| Value::Object(Map::new()));
        entry[control] = value;
        if let Some(path) = &self.path
            && let Err(error) = write(path, &self.devices)
        {
            eprintln!("isla-system: peripherals: state: {error}");
        }
    }
}

fn write(path: &Path, devices: &Map<String, Value>) -> std::io::Result<()> {
    if let Some(dir) = path.parent() {
        std::fs::create_dir_all(dir)?;
    }
    let fresh = path.with_extension("json.tmp");
    std::fs::write(&fresh, serde_json::to_vec(devices)?)?;
    std::fs::rename(&fresh, path)
}
