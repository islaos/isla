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

/// Where `backup` goes in Drive: its repository for a packed one, else
/// its destination, or the default one when it has none.
fn place(backup: &Backup, scope: &Scope, others: &[&Backup]) -> Result<String> {
    if backup.mode == Mode::Packed {
        if !scope.packed {
            bail!("{NO_PASSWORD}");
        }
        check_free(REPOSITORY_DIR, Mode::Packed, others)?;
        return Ok(REPOSITORY_DIR.into());
    }
    let dest = DrivePath::parse(&format!("drive:{}/{}", backup.remote, backup.dest))?.path;
    if dest.is_empty() {
        return unique_dest(Path::new(&backup.source), scope.host, others);
    }
    check_free(&dest, backup.mode, others)?;
    Ok(dest)
}

/// `Backup/<hostname>/<folder name>`.
pub fn default_dest(source: &Path, host: &str) -> String {
    let name = source.file_name().and_then(|n| n.to_str()).unwrap_or("Root");
    format!("Backup/{host}/{name}")
}

/// The default destination, with " 2", " 3" when another backup of the
/// account uses it.
fn unique_dest(source: &Path, host: &str, others: &[&Backup]) -> Result<String> {
    let base = default_dest(source, host);
    let mut candidates = std::iter::once(base.clone()).chain((2..100).map(|n| format!("{base} {n}")));
    if let Some(dest) = candidates.find(|dest| check_free(dest, Mode::Copy, others).is_ok()) {
        return Ok(dest);
    }
    check_free(&base, Mode::Copy, others)?;
    Ok(base)
}

/// Fails when `dest`, for a backup in `mode`, overlaps a folder of
/// another backup of the account, when a Copy or Mirror goes into the
/// packed repository's folder, or when a Mirror holds it (its sync would
/// move the repository into `Older versions`).
fn check_free(dest: &str, mode: Mode, others: &[&Backup]) -> Result<()> {
    let clash = match mode {
        Mode::Packed => false,
        Mode::Copy => within(dest, REPOSITORY_DIR),
        Mode::Mirror => nested(dest, REPOSITORY_DIR),
    };
    if clash {
        bail!("Drive folder {REPOSITORY_DIR} holds the packed backups");
    }
    match overlapping(dest, mode, others) {
        Some(other) => bail!("Drive folder overlaps the backup of {}", other.source),
        None => Ok(()),
    }
}

/// The backup among `others` (of the same account) whose destination or
/// `Older versions` folder is, holds or sits inside `dest`, or sits
/// inside `dest`'s `Older versions`. Packed backups have no `Older
/// versions` and never overlap each other.
fn overlapping<'a>(dest: &str, mode: Mode, others: &[&'a Backup]) -> Option<&'a Backup> {
    let packed = |m: Mode| m == Mode::Packed;
    let mine = (!packed(mode)).then(|| older(dest));
    others.iter().copied().filter(|b| !(packed(mode) && packed(b.mode))).find(|b| {
        nested(dest, &b.dest)
            || (!packed(b.mode) && nested(dest, &older(&b.dest)))
            || mine.as_deref().is_some_and(|mine| nested(mine, &b.dest))
    })
}

/// Whether `a` is, or is inside, `b`.
fn within(a: &str, b: &str) -> bool {
    b.is_empty() || a.strip_prefix(b).is_some_and(|rest| rest.is_empty() || rest.starts_with('/'))
}

/// Whether one of two Drive folders is, or is inside, the other.
fn nested(a: &str, b: &str) -> bool {
    within(a, b) || within(b, a)
}

/// The `Older versions` folder beside destination `dest`.
fn older(dest: &str) -> String {
    DrivePath::new("", dest).parent().join("Older versions").path
}

/// This machine's name.
pub fn hostname() -> String {
    let mut buf = [0u8; 256];
    // SAFETY: gethostname writes at most `len` bytes into the buffer.
    let ok = unsafe { libc::gethostname(buf.as_mut_ptr().cast(), buf.len()) } == 0;
    let end = buf.iter().position(|&b| b == 0).unwrap_or(buf.len());
    let name = if ok { String::from_utf8_lossy(&buf[..end]).trim().to_owned() } else { String::new() };
    if name.is_empty() { "computer".into() } else { name }
}

/// A new id, four lower case letters and digits, unused in `config`.
pub fn new_id(config: &Config) -> String {
    const DIGITS: &[u8] = b"0123456789abcdefghijklmnopqrstuvwxyz";
    loop {
        let mut hasher = RandomState::new().build_hasher();
        hasher.write_u128(
            std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap_or_default().as_nanos(),
        );
        let mut n = hasher.finish();
        let id: String = (0..4)
            .map(|_| {
                let digit = DIGITS[(n % 36) as usize] as char;
                n /= 36;
                digit
            })
            .collect();
        if config.backup(&id).is_err() {
            return id;
        }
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
