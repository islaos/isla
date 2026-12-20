// The cache's bookkeeping: busy folders, delayed saves, drops.

use super::*;

impl Cache {
    /// Marks the folder as read in the background; false when it is.
    pub(super) fn claim(&self, dir: &DrivePath) -> bool {
        lock(&self.busy).insert(dir.to_string())
    }

    pub(super) fn release(&self, dir: &DrivePath) {
        lock(&self.busy).remove(&dir.to_string());
    }

    /// Writes the changed files once `save_after` passed.
    pub(super) fn save_soon(self: &Arc<Self>) {
        if self.saving.swap(true, Ordering::SeqCst) {
            return;
        }
        let cache = Arc::clone(self);
        std::thread::spawn(move || {
            std::thread::sleep(cache.save_after);
            cache.flush();
        });
    }

    /// Writes the files of the remotes changed since the last write.
    pub fn flush(&self) {
        self.saving.store(false, Ordering::SeqCst);
        let files = lock(&self.store).take_dirty();
        for (file, bytes) in files {
            let _ = crate::fs::recents::write_atomic(&file, &bytes, 0o600);
        }
    }

    /// Removes the copies `drop` hits.
    pub fn drop_copies(self: &Arc<Self>, drop: Forget) {
        let remote = drop.remote.clone();
        self.store(&remote).drop_copies(drop);
        self.save_soon();
    }

    /// Forgets the remotes not in `accounts`, and their files.
    pub fn keep_accounts(&self, accounts: &[String]) {
        lock(&self.store).keep_only(accounts);
    }
}
