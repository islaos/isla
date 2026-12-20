// The store's saving side: keeping only known accounts, taking changed files.

use super::*;

impl Store {
    /// Forgets every remote not in `accounts`, and removes its file.
    pub fn keep_only(&mut self, accounts: &[String]) {
        self.remotes.retain(|remote, _| accounts.contains(remote));
        let Ok(files) = std::fs::read_dir(&self.dir) else { return };
        for file in files.flatten() {
            let name = file.file_name().to_string_lossy().into_owned();
            let remote = name.strip_prefix("lists-").and_then(|rest| rest.strip_suffix(".json"));
            if remote.is_some_and(|remote| !accounts.iter().any(|a| a == remote)) {
                let _ = std::fs::remove_file(file.path());
            }
        }
    }

    /// The files of the remotes changed since the last save, with their
    /// contents; they count as saved.
    pub fn take_dirty(&mut self) -> Vec<(PathBuf, Vec<u8>)> {
        let dir = self.dir.clone();
        self.remotes
            .iter_mut()
            .filter(|(_, remote)| remote.dirty)
            .filter_map(|(name, remote)| {
                remote.dirty = false;
                Some((Store::file(&dir, name), serde_json::to_vec(&*remote).ok()?))
            })
            .collect()
    }
}
