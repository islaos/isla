//! The remotes rclone has (`rclone listremotes --long`), cached until
//! rclone.conf (the file `rclone config file` names) changes or Isla
//! changes them, and new sections written into that file.

use std::path::PathBuf;
use std::sync::{LazyLock, Mutex};
use std::time::SystemTime;

use anyhow::{Result, bail};

use super::super::rclone;
use crate::fs::sys::lock;

/// The remotes as last listed, and rclone.conf's mtime then.
struct Listed {
    mtime: Option<SystemTime>,
    remotes: Vec<(String, String)>,
}

static LISTED: Mutex<Option<Listed>> = Mutex::new(None);
static CONF: LazyLock<Option<PathBuf>> = LazyLock::new(ask_conf_file);

/// The path in `rclone config file` output: its last line, whether the
/// file exists yet or not.
pub(super) fn parse_conf_file(text: &str) -> Option<PathBuf> {
    text.lines().map(str::trim).rfind(|line| !line.is_empty()).map(PathBuf::from)
}

fn ask_conf_file() -> Option<PathBuf> {
    rclone::output(&["config", "file"]).ok().as_deref().and_then(parse_conf_file)
}

fn conf_mtime() -> Option<SystemTime> {
    CONF.as_ref().and_then(|path| std::fs::metadata(path).and_then(|m| m.modified()).ok())
}

/// Every remote rclone has, of any type: the cached list while
/// rclone.conf is unchanged. A fresh list drops the listing cache of
/// remotes that are no longer accounts.
pub fn remotes() -> Vec<(String, String)> {
    let mtime = conf_mtime();
    let mut listed = lock(&LISTED);
    if let Some(cached) = listed.as_ref().filter(|cached| cached.mtime == mtime) {
        return cached.remotes.clone();
    }
    let remotes = match rclone::output(&["listremotes", "--long"]) {
        Ok(text) => {
            let remotes = super::parse_remotes(&text);
            let drives: Vec<String> =
                remotes.iter().filter(|(_, kind)| kind == "drive").map(|(name, _)| name.clone()).collect();
            super::cache::keep_accounts(&drives);
            remotes
        }
        Err(_) => Vec::new(),
    };
    *listed = Some(Listed { mtime, remotes: remotes.clone() });
    remotes
}

/// The accounts: the remotes of type `drive`, in rclone's order.
pub fn accounts() -> Vec<String> {
    remotes().into_iter().filter(|(_, kind)| kind == "drive").map(|(name, _)| name).collect()
}

/// Lists the remotes again on the next ask (after a connect, a cancel or
/// a rename).
pub fn forget() {
    *lock(&LISTED) = None;
}

/// `conf` with a `[name]` drive section (scope drive, and the OAuth
/// client when given) added at its end.
pub(super) fn with_section(conf: &str, name: &str, client: Option<&(String, String)>) -> String {
    let mut text = conf.to_owned();
    if !text.is_empty() && !text.ends_with('\n') {
        text.push('\n');
    }
    if !text.is_empty() {
        text.push('\n');
    }
    text.push_str(&format!("[{name}]\ntype = drive\nscope = drive\n"));
    if let Some((id, secret)) = client {
        text.push_str(&format!("client_id = {id}\nclient_secret = {secret}\n"));
    }
    text
}

/// Adds remote `name` to rclone.conf (atomically, mode 0600), keeping
/// the rest of the file; the secret never shows on a command line.
pub fn add_section(name: &str, client: Option<&(String, String)>) -> Result<()> {
    let Some(path) = CONF.as_ref() else { bail!("rclone does not say where its config is") };
    let conf = match std::fs::read_to_string(path) {
        Ok(text) => text,
        Err(e) if e.kind() == std::io::ErrorKind::NotFound => String::new(),
        Err(e) => return Err(crate::fs::sys::io_err(e, path)),
    };
    if conf.trim_start().starts_with("# Encrypted rclone configuration") {
        bail!("the rclone config is encrypted; add the account with rclone itself");
    }
    if client.is_some_and(|(id, secret)| format!("{id}{secret}").contains(['\n', '\r'])) {
        bail!("the OAuth client of the other account is not one line");
    }
    crate::fs::recents::write_atomic(path, with_section(&conf, name, client).as_bytes(), 0o600)?;
    forget();
    Ok(())
}
