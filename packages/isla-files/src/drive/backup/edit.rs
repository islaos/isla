//! Making and changing backups: drafts from the island with their
//! defaults (destination `Backup/<hostname>/<folder name>`, made unique
//! with " 2", " 3", daily at 03:00; always `Backup/Packed` for a packed
//! one), checks (a Drive account, a Drive folder no other backup of it
//! uses, a password for packed ones), new ids, and removal.

use std::collections::hash_map::RandomState;
use std::hash::{BuildHasher, Hasher};
use std::path::Path;

use anyhow::{Result, bail};
use serde::Deserialize;
use serde_json::Value;

use super::super::config::{Backup, Config, Mode};
use super::super::path::{DrivePath, valid_remote};
use super::super::restic::{NO_PASSWORD, REPOSITORY_DIR};
use super::schedule::parse_daily;

pub const DEFAULT_DAILY: &str = "03:00";

/// A Backup as the island sends it: anything left out keeps its value,
/// or its default for a new one.
#[derive(Deserialize, Default)]
#[serde(default)]
pub struct Draft {
    id: Option<String>,
    source: Option<String>,
    remote: Option<String>,
    dest: Option<String>,
    mode: Option<Mode>,
    daily: Option<String>,
}

/// What a draft is checked against: this machine's name, the Drive
/// accounts, the saved backups and whether packed backups can be made.
pub struct Scope<'a> {
    pub host: &'a str,
    pub accounts: &'a [String],
    pub backups: &'a [Backup],
    pub packed: bool,
}

impl Draft {
    pub fn parse(value: &Value) -> Result<Draft> {
        Ok(Draft::deserialize(value)?)
    }

    pub fn id(&self) -> Option<&str> {
        self.id.as_deref().filter(|id| !id.is_empty())
    }

    /// The backup this draft makes of `old` (a new one's defaults when
    /// `None`), checked against `scope`.
    pub fn apply(self, old: Option<&Backup>, scope: &Scope) -> Result<Backup> {
        let mut backup =
            old.cloned().unwrap_or_else(|| Backup { daily: DEFAULT_DAILY.into(), ..Backup::default() });
        let set = |field: &mut String, value: Option<String>| {
            if let Some(value) = value {
                *field = value.trim().to_owned();
            }
        };
        set(&mut backup.source, self.source);
        set(&mut backup.remote, self.remote);
        set(&mut backup.dest, self.dest);
        set(&mut backup.daily, self.daily);
        if let Some(mode) = self.mode {
            backup.mode = mode;
        }
        let source = Path::new(&backup.source);
        if !source.is_absolute() || !source.is_dir() {
            bail!("not a folder: {}", backup.source);
        }
        if !valid_remote(&backup.remote) || !scope.accounts.contains(&backup.remote) {
            bail!("not an account: {}", backup.remote);
        }
        if !backup.daily.is_empty() && parse_daily(&backup.daily).is_none() {
            bail!("not a time of day: {}", backup.daily);
        }
        let others: Vec<&Backup> =
            scope.backups.iter().filter(|b| b.id != backup.id && b.remote == backup.remote).collect();
        backup.dest = place(&backup, scope, &others)?;
        Ok(backup)
    }
}

/// Saves a draft into `config` (a new backup without an id), checked
/// against the Drive `accounts` and whether packed backups can be made;
/// returns the backup as saved.
pub fn save(
    config: &mut Config,
    draft: Draft,
    host: &str,
    accounts: &[String],
    packed: bool,
    now: i64,
) -> Result<Backup> {
    let scope = Scope { host, accounts, backups: &config.backups, packed };
    let Some(id) = draft.id().map(str::to_owned) else {
        let mut backup = draft.apply(None, &scope)?;
        backup.id = new_id(config);
        backup.created = now;
        config.backups.push(backup.clone());
        return Ok(backup);
    };
    let updated = draft.apply(Some(config.backup(&id)?), &scope)?;
    if let Some(slot) = config.backups.iter_mut().find(|b| b.id == id) {
        slot.clone_from(&updated);
    }
    Ok(updated)
}

mod place;
pub use place::*;

mod ident;
pub use ident::*;
