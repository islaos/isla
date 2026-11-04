//! `$XDG_CONFIG_HOME/isla/drive.json`: the accounts' labels and the
//! backups, read whole and written atomically under one lock.

use std::collections::BTreeMap;
use std::path::{Path, PathBuf};
use std::sync::Mutex;

use anyhow::{Result, anyhow};
use serde::{Deserialize, Serialize};

use crate::fs::sys;

/// Isla's own facts about an account.
#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct Account {
    pub label: String,
}

#[derive(Serialize, Deserialize, Default, Clone, Copy, Debug, PartialEq, Eq)]
#[serde(rename_all = "lowercase")]
pub enum Mode {
    /// `rclone copy`: nothing in Drive is ever removed.
    #[default]
    Copy,
    /// `rclone sync`: Drive matches the folder.
    Mirror,
    /// `restic backup` into the account's repository, `Backup/Packed`.
    Packed,
}

/// A folder backed up to Drive (PROTOCOL.md, "Backups", less `status`).
#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct Backup {
    pub id: String,
    pub source: String,
    pub remote: String,
    pub dest: String,
    pub mode: Mode,
    /// "HH:MM" every day, or "" for only when asked.
    pub daily: String,
    pub created: i64,
}

#[derive(Serialize, Deserialize, Default, Clone, Debug, PartialEq)]
#[serde(default)]
pub struct Config {
    pub accounts: BTreeMap<String, Account>,
    pub backups: Vec<Backup>,
}

impl Config {
    pub fn backup(&self, id: &str) -> Result<&Backup> {
        self.backups.iter().find(|b| b.id == id).ok_or_else(|| anyhow!("no backup {id}"))
    }

    /// The account's label: Isla's, else from the remote's name.
    pub fn label(&self, remote: &str) -> String {
        match self.accounts.get(remote) {
            Some(account) if !account.label.trim().is_empty() => account.label.clone(),
            _ => default_label(remote),
        }
    }
}

/// The remote's name without a leading `gdrive-` or `drive-`, first
/// letter upper case: `gdrive-pessoal` is "Pessoal".
pub fn default_label(remote: &str) -> String {
    let bare = remote.strip_prefix("gdrive-").or_else(|| remote.strip_prefix("drive-")).unwrap_or(remote);
    let bare = if bare.is_empty() { remote } else { bare };
    let mut chars = bare.chars();
    chars.next().map(|first| first.to_uppercase().chain(chars).collect()).unwrap_or_default()
}

pub fn dir() -> PathBuf {
    sys::config_home().join("isla")
}

pub fn file() -> PathBuf {
    dir().join("drive.json")
}

/// The config in `file`; a missing one reads as empty, a damaged one
/// fails.
pub fn read(file: &Path) -> Result<Config> {
    match std::fs::read(file) {
        Ok(bytes) => serde_json::from_slice(&bytes).map_err(|e| anyhow!("{}: {e}", file.display())),
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => Ok(Config::default()),
        Err(e) => Err(sys::io_err(e, file)),
    }
}

/// The config in `file`, empty when it cannot be read.
pub fn load_from(file: &Path) -> Config {
    read(file).unwrap_or_else(|e| {
        eprintln!("isla-files: {e:#}");
        Config::default()
    })
}

pub fn save_to(file: &Path, config: &Config) -> Result<()> {
    let bytes = serde_json::to_vec_pretty(config)?;
    crate::fs::recents::write_atomic(file, &bytes, 0o600)
}

pub fn load() -> Config {
    load_from(&file())
}

static LOCK: Mutex<()> = Mutex::new(());

/// Reads the config, applies `change` and writes it back when it succeeds
/// (never over a damaged file, which stays for the user to see).
pub fn update<T>(change: impl FnOnce(&mut Config) -> Result<T>) -> Result<T> {
    let _guard = sys::lock(&LOCK);
    let file = file();
    let mut config = read(&file)?;
    let result = change(&mut config)?;
    save_to(&file, &config)?;
    Ok(result)
}
