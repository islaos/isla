//! What drops kept listings: `driveMkdir` (the folder it made one in, and
//! that folder's parent), a `driveCopy` that ends (its destination, the
//! parent, the trees of the folders copied), a backup run that ended
//! (its destination's and `Older versions`' trees, read before the end,
//! and the folder holding both), and an account that is gone (its file).

use super::super::super::config::Backup;
use super::super::super::path::DrivePath;
use super::super::list::OLDER_VERSIONS;
use super::global;
use super::store::Forget;

/// What `driveMkdir` in `dir` drops.
pub fn mkdir_drop(dir: &DrivePath) -> Forget {
    let folders = vec![dir.path.clone(), dir.parent().path];
    Forget { remote: dir.remote.clone(), trees: Vec::new(), folders, before: i64::MAX }
}

/// What a `driveCopy` into `dest`, which copied folders into `trees`,
/// drops.
pub fn copy_drop(dest: &DrivePath, trees: &[DrivePath]) -> Forget {
    Forget {
        remote: dest.remote.clone(),
        trees: trees.iter().map(|tree| tree.path.clone()).collect(),
        folders: vec![dest.path.clone(), dest.parent().path],
        before: i64::MAX,
    }
}

/// What a run of `backup` that ended at `finished` drops: the copies of
/// what it wrote that were read before.
pub fn backup_drop(backup: &Backup, finished: i64) -> Forget {
    let dest = DrivePath::new(&backup.remote, &backup.dest);
    let parent = dest.parent();
    Forget {
        remote: backup.remote.clone(),
        trees: vec![dest.path.clone(), parent.join(OLDER_VERSIONS).path],
        folders: vec![parent.path],
        before: finished,
    }
}

/// `driveMkdir` made a folder in `dir`.
pub fn made_in(dir: &DrivePath) {
    global().drop_copies(mkdir_drop(dir));
}

/// A `driveCopy` into `dest` ended.
pub fn copied(dest: &DrivePath, trees: &[DrivePath]) {
    global().drop_copies(copy_drop(dest, trees));
}

/// A run of `backup` ended at `finished` (seen in its state file).
pub fn run_ended(backup: &Backup, finished: i64) {
    global().drop_copies(backup_drop(backup, finished));
}

/// The accounts are `accounts`: the others lose their files.
pub fn keep_accounts(accounts: &[String]) {
    global().keep_accounts(accounts);
}
