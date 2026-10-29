//! The first page of each box (and inbox category) as last listed, under
//! `$XDG_CACHE_HOME/isla/mail/<account>/`, sent ahead of a fresh `list`
//! as a `cached` part.

use std::os::unix::fs::DirBuilderExt;
use std::path::PathBuf;

use serde_json::Value;

fn safe(text: &str) -> String {
    text.chars().map(|c| if c.is_ascii_alphanumeric() || c == '-' || c == '_' { c } else { '_' }).collect()
}

fn root() -> Option<PathBuf> {
    let base = std::env::var_os("XDG_CACHE_HOME")
        .filter(|d| !d.is_empty())
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(|h| PathBuf::from(h).join(".cache")))?;
    Some(base.join("isla").join("mail"))
}

fn path(account: &str, box_id: &str, category: &str) -> Option<PathBuf> {
    let name = format!("{}.{}.json", safe(box_id), safe(category));
    Some(root()?.join(safe(account)).join(name))
}

pub fn read(account: &str, box_id: &str, category: &str) -> Option<Value> {
    let text = std::fs::read_to_string(path(account, box_id, category)?).ok()?;
    serde_json::from_str(&text).ok()
}

/// Writes through a temporary file, so a reader never sees half of it;
/// the folders are the user's alone (mail is private).
pub fn write(account: &str, box_id: &str, category: &str, value: &Value) {
    let Some(path) = path(account, box_id, category) else { return };
    let result = (|| {
        std::fs::DirBuilder::new().recursive(true).mode(0o700).create(path.parent()?).ok()?;
        let temporary = path.with_extension("tmp");
        std::fs::write(&temporary, value.to_string()).ok()?;
        std::fs::rename(&temporary, &path).ok()
    })();
    if result.is_none() {
        eprintln!("isla-mail: could not write {}", path.display());
    }
}
