// The shared cache and its readers: global, known, kept, now, differs.

use super::*;

pub fn global() -> &'static Arc<Cache> {
    &GLOBAL
}

/// What the parent folder's kept copy says of `path`, reading nothing:
/// whether it is a folder, its size (0 when unknown) and mtime.
pub fn known(path: &DrivePath) -> Option<(bool, i64, i64)> {
    let parent = path.parent();
    let item = GLOBAL.store(&path.remote).item(&parent, path.name())?;
    Some((item.dir, item.size, item.mtime))
}

/// The kept copy of folder `dir`'s items, reading nothing.
pub fn kept(dir: &DrivePath) -> Option<Vec<Item>> {
    GLOBAL.store(&dir.remote).get(dir).map(|kept| kept.items)
}

pub(super) fn cache_dir() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .filter(|dir| dir.is_absolute())
        .unwrap_or_else(|| crate::entry::home().join(".cache"))
        .join("isla/drive")
}

pub fn now() -> i64 {
    chrono::Utc::now().timestamp()
}

/// Whether two listings differ in names, sizes, mtimes or folders.
pub fn differs(a: &[Item], b: &[Item]) -> bool {
    let keys = |items: &[Item]| {
        let mut keys: Vec<_> = items.iter().map(|i| (i.name.clone(), i.dir, i.size, i.mtime)).collect();
        keys.sort();
        keys
    };
    keys(a) != keys(b)
}
