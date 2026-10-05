//! Long file operations (copy, move, trash, delete, restore, empty trash,
//! and in `archive` extract and compress) as jobs: one thread each, `job`
//! events with byte progress, cancel, and conflicts that wait for
//! `resolve`. PROTOCOL.md, "Operations" and "Archives".

pub mod archive;

use std::collections::HashMap;
use std::fs::{File, FileTimes, Metadata, OpenOptions};
use std::io::{ErrorKind, Read, Write};
use std::os::fd::AsRawFd;
use std::os::unix::fs::{MetadataExt, OpenOptionsExt, PermissionsExt};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::{Arc, Condvar, LazyLock, Mutex, PoisonError};
use std::time::{Duration, Instant, SystemTime};

use anyhow::{Result, anyhow, bail};
use serde_json::{Value, json};

use super::sys::lock;
use super::{names, sys, trash};

/// Progress events at most this often (plus every state change).
const TICK: Duration = Duration::from_millis(100);
const CHUNK: usize = 4 << 20;

#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Policy {
    Ask,
    Replace,
    Skip,
    Rename,
}

impl Policy {
    pub fn parse(text: &str) -> Result<Policy> {
        Ok(match text {
            "ask" => Policy::Ask,
            "replace" => Policy::Replace,
            "skip" => Policy::Skip,
            "rename" => Policy::Rename,
            other => bail!("unknown conflict policy `{other}`"),
        })
    }
}

/// A running job as other threads see it: the cancel flag and the slot a
/// `resolve` answer lands in.
pub struct Job {
    id: u64,
    cancelled: AtomicBool,
    answer: Mutex<Option<(Policy, bool)>>,
    wake: Condvar,
}

static JOBS: LazyLock<Mutex<HashMap<u64, Arc<Job>>>> = LazyLock::new(Default::default);

fn register() -> Arc<Job> {
    let job = Arc::new(Job {
        id: crate::proto::next_id(),
        cancelled: AtomicBool::new(false),
        answer: Mutex::new(None),
        wake: Condvar::new(),
    });
    lock(&JOBS).insert(job.id, job.clone());
    job
}

fn lookup(id: u64) -> Result<Arc<Job>> {
    lock(&JOBS).get(&id).cloned().ok_or_else(|| anyhow!("no job {id}"))
}

pub fn cancel(id: u64) -> Result<()> {
    let job = lookup(id)?;
    job.cancelled.store(true, Ordering::SeqCst);
    // Take the lock so a job between its check and its wait cannot miss it.
    let _guard = lock(&job.answer);
    job.wake.notify_all();
    Ok(())
}

/// Answers a job's conflict: `action` is `replace`, `skip`, `rename` or
/// `cancel`; `all` applies it to every later conflict of the job.
pub fn resolve(id: u64, action: &str, all: bool) -> Result<()> {
    if action == "cancel" {
        return cancel(id);
    }
    let policy = Policy::parse(action)?;
    if policy == Policy::Ask {
        bail!("`ask` is not an answer");
    }
    let job = lookup(id)?;
    *lock(&job.answer) = Some((policy, all));
    job.wake.notify_all();
    Ok(())
}

/// Where job events go: stdout for real jobs, a test's collector in tests.
pub type Sink = Arc<dyn Fn(Value) + Send + Sync>;

/// The user cancelled; unwinds the job without an error message.
#[derive(Debug)]
struct Cancelled;

impl std::fmt::Display for Cancelled {
    fn fmt(&self, f: &mut std::fmt::Formatter) -> std::fmt::Result {
        f.write_str("cancelled")
    }
}

impl std::error::Error for Cancelled {}

/// The state of one job while its thread runs.
pub struct Run {
    job: Arc<Job>,
    kind: &'static str,
    sink: Sink,
    policy: Policy,
    bytes: u64,
    total_bytes: u64,
    files: u64,
    total_files: u64,
    current: String,
    last: Instant,
    results: Vec<String>,
}

/// How a job ended; the island reads it from the last event, tests from
/// here.
#[cfg_attr(not(test), allow(dead_code))]
#[derive(Debug)]
pub struct Outcome {
    pub state: &'static str,
    pub results: Vec<String>,
    pub error: String,
}

impl Run {
    fn event(&mut self, state: &str, extra: Value) {
        let mut fields = json!({
            "job": self.job.id,
            "kind": self.kind,
            "state": state,
            "bytes": self.bytes,
            "totalBytes": self.total_bytes,
            "files": self.files,
            "totalFiles": self.total_files,
            "current": self.current,
            "error": "",
        });
        if let (Some(map), Value::Object(extra)) = (fields.as_object_mut(), extra) {
            map.extend(extra);
        }
        self.last = Instant::now();
        (self.sink)(fields);
    }

    fn tick(&mut self) {
        if self.last.elapsed() >= TICK {
            self.event("running", Value::Null);
        }
    }

    fn check(&self) -> Result<()> {
        if self.job.cancelled.load(Ordering::SeqCst) { Err(Cancelled.into()) } else { Ok(()) }
    }

    fn set_current(&mut self, path: &Path) {
        self.current = path.to_string_lossy().into_owned();
        self.tick();
    }

    fn add_bytes(&mut self, n: u64) {
        self.bytes += n;
        self.tick();
    }

    fn file_done(&mut self) {
        self.files += 1;
        self.tick();
    }

    /// Counts a whole tree as done without touching it (skipped, renamed).
    fn count_tree(&mut self, path: &Path) {
        let (bytes, files) = measure(path);
        self.bytes += bytes;
        self.files += files;
        self.tick();
    }

    /// What to do about `target` already existing for `source`.
    fn decide(&mut self, source: &Path, target: &Path) -> Result<Policy> {
        if self.policy != Policy::Ask {
            return Ok(self.policy);
        }
        let entry = |p: &Path| crate::entry::entry(p, true).unwrap_or(Value::Null);
        self.event("conflict", json!({ "source": entry(source), "target": entry(target) }));
        let job = self.job.clone();
        let mut answer = lock(&job.answer);
        let (policy, all) = loop {
            if job.cancelled.load(Ordering::SeqCst) {
                return Err(Cancelled.into());
            }
            if let Some(answer) = answer.take() {
                break answer;
            }
            answer = job.wake.wait(answer).unwrap_or_else(PoisonError::into_inner);
        };
        drop(answer);
        if all {
            self.policy = policy;
        }
        self.event("running", Value::Null);
        Ok(policy)
    }
}

/// Starts a job on its own thread; returns its id for the reply.
pub fn spawn(
    kind: &'static str,
    policy: Policy,
    work: impl FnOnce(&mut Run) -> Result<()> + Send + 'static,
) -> u64 {
    let job = register();
    let id = job.id;
    let sink: Sink = Arc::new(|fields| crate::proto::event("job", fields));
    std::thread::spawn(move || {
        run(job, kind, policy, sink, work);
    });
    id
}

/// Runs `work` as job `job` on this thread and sends its last event.
fn run(
    job: Arc<Job>,
    kind: &'static str,
    policy: Policy,
    sink: Sink,
    work: impl FnOnce(&mut Run) -> Result<()>,
) -> Outcome {
    let mut run = Run {
        job: job.clone(),
        kind,
        sink,
        policy,
        bytes: 0,
        total_bytes: 0,
        files: 0,
        total_files: 0,
        current: String::new(),
        last: Instant::now(),
        results: Vec::new(),
    };
    run.event("running", Value::Null);
    let result = work(&mut run);
    lock(&JOBS).remove(&job.id);
    let outcome = match result {
        Ok(()) => {
            let results = std::mem::take(&mut run.results);
            run.event("done", json!({ "results": results }));
            Outcome { state: "done", results, error: String::new() }
        }
        Err(e) if e.is::<Cancelled>() => {
            run.event("cancelled", Value::Null);
            Outcome { state: "cancelled", results: run.results.clone(), error: String::new() }
        }
        Err(e) => {
            let error = format!("{e:#}");
            run.event("failed", json!({ "error": error }));
            Outcome { state: "failed", results: run.results.clone(), error }
        }
    };
    if matches!(kind, "trash" | "delete" | "restore" | "emptyTrash") {
        super::watch::trash_job_done();
    }
    outcome
}

/// (bytes, files) under `path`, not following symlinks. Directories do
/// not count as files.
pub fn measure(path: &Path) -> (u64, u64) {
    let Ok(meta) = std::fs::symlink_metadata(path) else { return (0, 0) };
    if !meta.is_dir() {
        return (meta.len(), 1);
    }
    let mut total = (0, 0);
    if let Ok(dir) = std::fs::read_dir(path) {
        for entry in dir.flatten() {
            let (bytes, files) = measure(&entry.path());
            total.0 += bytes;
            total.1 += files;
        }
    }
    total
}

fn name_of(path: &Path) -> Result<&str> {
    path.file_name().and_then(|n| n.to_str()).ok_or_else(|| anyhow!("bad name: {}", path.display()))
}

/// The parent of `path` resolved, joined with its own (unresolved) name.
fn resolved(path: &Path) -> Result<PathBuf> {
    let parent = path.parent().ok_or_else(|| anyhow!("cannot use {}", path.display()))?;
    let parent = std::fs::canonicalize(parent).map_err(|e| sys::io_err(e, parent))?;
    Ok(parent.join(name_of(path)?))
}

/// Copies (`mv` false) or moves `sources` into the directory `dest`.
pub fn transfer(run: &mut Run, sources: &[PathBuf], dest: &Path, mv: bool) -> Result<()> {
    let dest = std::fs::canonicalize(dest).map_err(|e| sys::io_err(e, dest))?;
    if !dest.is_dir() {
        bail!("{} is not a folder", dest.display());
    }
    let mut plan = Vec::new();
    for source in sources {
        let source = resolved(source)?;
        let meta = std::fs::symlink_metadata(&source).map_err(|e| sys::io_err(e, &source))?;
        if meta.is_dir() && dest.starts_with(&source) {
            let verb = if mv { "move" } else { "copy" };
            bail!("Cannot {verb} “{}” into itself", name_of(&source)?);
        }
        let (bytes, files) = measure(&source);
        run.total_bytes += bytes;
        run.total_files += files;
        plan.push((source, meta));
    }
    run.event("running", Value::Null);
    for (source, meta) in plan {
        run.check()?;
        let name = name_of(&source)?.to_owned();
        let same_dir = source.parent() == Some(dest.as_path());
        if same_dir && mv {
            // Moving a file onto itself: nothing to do.
            run.count_tree(&source);
            continue;
        }
        let target = if same_dir { names::keep_both(&dest, &name, meta.is_dir()) } else { dest.join(&name) };
        if let Some(path) = place(run, &source, &meta, target, mv)? {
            run.results.push(path.to_string_lossy().into_owned());
        }
    }
    Ok(())
}

/// Puts `source` at `target`, settling a conflict first. Returns the path
/// written, or `None` when skipped.
fn place(
    run: &mut Run,
    source: &Path,
    meta: &Metadata,
    target: PathBuf,
    mv: bool,
) -> Result<Option<PathBuf>> {
    run.check()?;
    let mut target = target;
    if let Ok(existing) = std::fs::symlink_metadata(&target) {
        if existing.dev() == meta.dev() && existing.ino() == meta.ino() {
            run.count_tree(source);
            return Ok(None);
        }
        match run.decide(source, &target)? {
            Policy::Skip => {
                run.count_tree(source);
                return Ok(None);
            }
            Policy::Rename => {
                let parent = target.parent().unwrap_or(Path::new("/")).to_path_buf();
                target = names::keep_both(&parent, name_of(&target)?, meta.is_dir());
            }
            Policy::Replace if meta.is_dir() && existing.is_dir() => {
                // Folder onto folder merges, asking again for clashing children.
                merge(run, source, &target, mv)?;
                return Ok(Some(target));
            }
            Policy::Replace | Policy::Ask => remove_tree(None, &target)?,
        }
    }
    if mv {
        move_to(run, source, meta, &target)?;
    } else {
        copy_tree(run, source, meta, &target)?;
    }
    Ok(Some(target))
}

fn merge(run: &mut Run, source: &Path, target: &Path, mv: bool) -> Result<()> {
    let children = std::fs::read_dir(source).map_err(|e| sys::io_err(e, source))?;
    for child in children {
        let child = child?;
        let meta = std::fs::symlink_metadata(child.path())?;
        place(run, &child.path(), &meta, target.join(child.file_name()), mv)?;
    }
    if mv {
        // Skipped children keep the source folder alive; that is fine.
        let _ = std::fs::remove_dir(source);
    }
    Ok(())
}

/// rename(2) that never replaces an existing target.
pub fn rename_noreplace(from: &Path, to: &Path) -> std::io::Result<()> {
    use std::ffi::CString;
    use std::os::unix::ffi::OsStrExt;
    let c = |p: &Path| {
        CString::new(p.as_os_str().as_bytes()).map_err(|_| std::io::Error::from(ErrorKind::InvalidInput))
    };
    let (from_c, to_c) = (c(from)?, c(to)?);
    // SAFETY: both are valid C strings; AT_FDCWD resolves them like rename.
    let rc = unsafe {
        libc::renameat2(
            libc::AT_FDCWD,
            from_c.as_ptr(),
            libc::AT_FDCWD,
            to_c.as_ptr(),
            libc::RENAME_NOREPLACE,
        )
    };
    if rc == 0 {
        return Ok(());
    }
    let error = std::io::Error::last_os_error();
    match error.raw_os_error() {
        // File systems without RENAME_NOREPLACE: the caller checked already.
        Some(libc::EINVAL) | Some(libc::ENOSYS) => std::fs::rename(from, to),
        _ => Err(error),
    }
}

/// Moves one tree: a rename on the same file system, else copy and delete.
fn move_to(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    run.set_current(source);
    match rename_noreplace(source, target) {
        Ok(()) => {
            run.count_tree(target);
            Ok(())
        }
        Err(e) if e.raw_os_error() == Some(libc::EXDEV) => {
            copy_tree(run, source, meta, target)?;
            remove_tree(None, source)
        }
        Err(e) => Err(sys::io_err(e, source)),
    }
}

fn copy_tree(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    run.check()?;
    run.set_current(source);
    let kind = meta.file_type();
    if kind.is_symlink() {
        let link = std::fs::read_link(source).map_err(|e| sys::io_err(e, source))?;
        std::os::unix::fs::symlink(link, target).map_err(|e| sys::io_err(e, target))?;
        // `measure` counted the link's own size; keep the totals even.
        run.add_bytes(meta.len());
        run.file_done();
    } else if kind.is_dir() {
        // Owner rwx while filling it; the real mode is set at the end.
        std::fs::create_dir(target).map_err(|e| sys::io_err(e, target))?;
        std::fs::set_permissions(target, std::fs::Permissions::from_mode(meta.mode() & 0o7777 | 0o700))?;
        let children = std::fs::read_dir(source).map_err(|e| sys::io_err(e, source))?;
        for child in children {
            let child = child?;
            let child_meta = std::fs::symlink_metadata(child.path())?;
            copy_tree(run, &child.path(), &child_meta, &target.join(child.file_name()))?;
        }
        std::fs::set_permissions(target, std::fs::Permissions::from_mode(meta.mode() & 0o7777))?;
        set_times(target, meta);
    } else if kind.is_file() {
        if let Err(e) = copy_file(run, source, meta, target) {
            let _ = std::fs::remove_file(target);
            return Err(e);
        }
        run.file_done();
    } else {
        // Sockets, pipes and devices are not copied.
        run.file_done();
    }
    Ok(())
}

fn set_times(path: &Path, meta: &Metadata) {
    let times = FileTimes::new()
        .set_accessed(meta.accessed().unwrap_or(SystemTime::now()))
        .set_modified(meta.modified().unwrap_or(SystemTime::now()));
    if let Ok(file) = File::open(path) {
        let _ = file.set_times(times);
    }
}

fn copy_file(run: &mut Run, source: &Path, meta: &Metadata, target: &Path) -> Result<()> {
    let mut from = File::open(source).map_err(|e| sys::io_err(e, source))?;
    let mut to = OpenOptions::new()
        .write(true)
        .create_new(true)
        .mode(meta.mode() & 0o777)
        .open(target)
        .map_err(|e| sys::io_err(e, target))?;
    // copy_file_range lets the kernel (or a reflinking fs) do the work.
    let mut kernel = true;
    loop {
        run.check()?;
        if kernel {
            // SAFETY: both fds are open for the lifetime of the call; null
            // offsets use and advance the file positions.
            let n = unsafe {
                libc::copy_file_range(
                    from.as_raw_fd(),
                    std::ptr::null_mut(),
                    to.as_raw_fd(),
                    std::ptr::null_mut(),
                    CHUNK,
                    0,
                )
            };
            if n > 0 {
                run.add_bytes(n as u64);
                continue;
            }
            if n == 0 {
                break;
            }
            let error = std::io::Error::last_os_error();
            match error.raw_os_error() {
                Some(libc::EXDEV | libc::ENOSYS | libc::EINVAL | libc::EOPNOTSUPP | libc::EPERM) => {
                    kernel = false
                }
                Some(libc::EINTR) => {}
                _ => return Err(sys::io_err(error, source)),
            }
            continue;
        }
        let mut buf = vec![0u8; 1 << 20];
        loop {
            run.check()?;
            let n = match from.read(&mut buf) {
                Ok(0) => break,
                Ok(n) => n,
                Err(e) if e.kind() == ErrorKind::Interrupted => continue,
                Err(e) => return Err(sys::io_err(e, source)),
            };
            to.write_all(&buf[..n]).map_err(|e| sys::io_err(e, target))?;
            run.add_bytes(n as u64);
        }
        break;
    }
    // The umask may have trimmed the mode; setuid bits are not carried.
    to.set_permissions(std::fs::Permissions::from_mode(meta.mode() & 0o777))?;
    let times = FileTimes::new()
        .set_accessed(meta.accessed().unwrap_or(SystemTime::now()))
        .set_modified(meta.modified().unwrap_or(SystemTime::now()));
    to.set_times(times)?;
    Ok(())
}

/// Deletes a tree, counting files on `run` when given (and honoring its
/// cancel flag).
fn remove_tree(mut run: Option<&mut Run>, path: &Path) -> Result<()> {
    let meta = std::fs::symlink_metadata(path).map_err(|e| sys::io_err(e, path))?;
    if let Some(run) = run.as_deref_mut() {
        run.check()?;
    }
    if meta.is_dir() {
        let children = std::fs::read_dir(path).map_err(|e| sys::io_err(e, path))?;
        for child in children {
            remove_tree(run.as_deref_mut(), &child?.path())?;
        }
        std::fs::remove_dir(path).map_err(|e| sys::io_err(e, path))?;
    } else {
        std::fs::remove_file(path).map_err(|e| sys::io_err(e, path))?;
        if let Some(run) = run {
            run.set_current(path);
            run.add_bytes(meta.len());
            run.file_done();
        }
    }
    Ok(())
}

pub fn trash_paths(run: &mut Run, paths: &[PathBuf]) -> Result<()> {
    run.total_files = paths.len() as u64;
    for path in paths {
        run.check()?;
        run.set_current(path);
        let item = trash::trash(path)?;
        run.results.push(item.to_string_lossy().into_owned());
        run.file_done();
    }
    Ok(())
}

/// Deletes forever; items inside a trash also lose their info file.
pub fn delete_paths(run: &mut Run, paths: &[PathBuf]) -> Result<()> {
    for path in paths {
        let (bytes, files) = measure(path);
        run.total_bytes += bytes;
        run.total_files += files;
    }
    for path in paths {
        remove_tree(Some(run), path)?;
        trash::forget(path);
    }
    Ok(())
}

pub fn restore_paths(run: &mut Run, items: &[PathBuf]) -> Result<()> {
    run.total_files = items.len() as u64;
    for item in items {
        run.check()?;
        let target = trash::restore_target(item)?;
        if let Some(parent) = target.parent() {
            std::fs::create_dir_all(parent).map_err(|e| sys::io_err(e, parent))?;
        }
        let meta = std::fs::symlink_metadata(item).map_err(|e| sys::io_err(e, item))?;
        let files_before = run.files;
        move_to(run, item, &meta, &target)?;
        // Progress here is per item, whatever the tree held.
        run.files = files_before + 1;
        trash::forget(item);
        run.results.push(target.to_string_lossy().into_owned());
    }
    Ok(())
}

pub fn empty_trash(run: &mut Run) -> Result<()> {
    let items = trash::items();
    for item in &items {
        let (bytes, files) = measure(item);
        run.total_bytes += bytes;
        run.total_files += files;
    }
    for item in &items {
        remove_tree(Some(run), item)?;
    }
    for leftover in trash::leftovers() {
        let _ = std::fs::remove_file(leftover);
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    fn quiet() -> Sink {
        Arc::new(|_| {})
    }

    fn sync(policy: Policy, work: impl FnOnce(&mut Run) -> Result<()>) -> Outcome {
        run(register(), "copy", policy, quiet(), work)
    }

    fn tree(root: &Path) {
        std::fs::create_dir_all(root.join("src/sub")).unwrap();
        std::fs::write(root.join("src/a.txt"), "aaa").unwrap();
        std::fs::write(root.join("src/sub/b.txt"), "bb").unwrap();
        std::os::unix::fs::symlink("a.txt", root.join("src/link")).unwrap();
        std::fs::create_dir(root.join("dest")).unwrap();
    }

    #[test]
    fn copy_preserves_tree_links_modes_and_times() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        std::fs::set_permissions(r.join("src/a.txt"), std::fs::Permissions::from_mode(0o640)).unwrap();
        let old = SystemTime::UNIX_EPOCH + Duration::from_secs(1_000_000);
        File::options().write(true).open(r.join("src/a.txt")).unwrap().set_modified(old).unwrap();
        let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src")], &r.join("dest"), false));
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(out.results, vec![r.join("dest/src").to_string_lossy()]);
        assert_eq!(std::fs::read_to_string(r.join("dest/src/sub/b.txt")).unwrap(), "bb");
        assert_eq!(std::fs::read_link(r.join("dest/src/link")).unwrap(), PathBuf::from("a.txt"));
        let meta = std::fs::metadata(r.join("dest/src/a.txt")).unwrap();
        assert_eq!(meta.mode() & 0o777, 0o640);
        assert_eq!(meta.modified().unwrap(), old);
        assert!(r.join("src/a.txt").exists());
    }

    #[test]
    fn copy_conflict_policies() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        std::fs::write(r.join("dest/a.txt"), "old").unwrap();
        let src = [r.join("src/a.txt")];

        let out = sync(Policy::Skip, |run| transfer(run, &src, &r.join("dest"), false));
        assert_eq!(out.state, "done");
        assert!(out.results.is_empty());
        assert_eq!(std::fs::read_to_string(r.join("dest/a.txt")).unwrap(), "old");

        let out = sync(Policy::Rename, |run| transfer(run, &src, &r.join("dest"), false));
        assert_eq!(out.results, vec![r.join("dest/a (2).txt").to_string_lossy()]);
        assert_eq!(std::fs::read_to_string(r.join("dest/a (2).txt")).unwrap(), "aaa");

        let out = sync(Policy::Replace, |run| transfer(run, &src, &r.join("dest"), false));
        assert_eq!(out.state, "done");
        assert_eq!(std::fs::read_to_string(r.join("dest/a.txt")).unwrap(), "aaa");
    }

    #[test]
    fn ask_waits_for_resolve() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        std::fs::write(r.join("dest/a.txt"), "old").unwrap();
        let job = register();
        let id = job.id;
        let events = Arc::new(Mutex::new(Vec::new()));
        let seen = events.clone();
        let sink: Sink = Arc::new(move |fields: Value| {
            if fields["state"] == "conflict" {
                assert_eq!(fields["target"]["name"], "a.txt");
                // Answer from another thread, like the island would.
                std::thread::spawn(move || resolve(id, "rename", true).unwrap());
            }
            seen.lock().unwrap().push(fields["state"].as_str().unwrap().to_owned());
        });
        let src = [r.join("src/a.txt")];
        let out = run(job, "copy", Policy::Ask, sink, |run| transfer(run, &src, &r.join("dest"), false));
        assert_eq!(out.state, "done");
        assert_eq!(out.results, vec![r.join("dest/a (2).txt").to_string_lossy()]);
        let events = events.lock().unwrap();
        assert!(events.contains(&"conflict".to_owned()));
        assert_eq!(events.last().unwrap(), "done");
    }

    #[test]
    fn copy_into_same_dir_keeps_both() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        let out = sync(Policy::Ask, |run| {
            transfer(run, &[r.join("src/a.txt"), r.join("src/sub")], &r.join("src"), false)
        });
        assert_eq!(out.state, "done", "{}", out.error);
        assert!(r.join("src/a (2).txt").exists());
        assert!(r.join("src/sub (2)/b.txt").exists());
    }

    #[test]
    fn copy_into_itself_fails() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src")], &r.join("src/sub"), false));
        assert_eq!(out.state, "failed");
        assert!(out.error.contains("into itself"), "{}", out.error);
        let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src")], &r.join("src"), true));
        assert_eq!(out.state, "failed");
    }

    #[test]
    fn move_across_dirs_and_onto_itself() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src/sub")], &r.join("dest"), true));
        assert_eq!(out.state, "done", "{}", out.error);
        assert!(!r.join("src/sub").exists());
        assert_eq!(std::fs::read_to_string(r.join("dest/sub/b.txt")).unwrap(), "bb");

        // Same place: a no-op, not a conflict.
        let out = sync(Policy::Ask, |run| transfer(run, &[r.join("src/a.txt")], &r.join("src"), true));
        assert_eq!(out.state, "done");
        assert!(out.results.is_empty());
        assert!(r.join("src/a.txt").exists());
    }

    #[test]
    fn move_replace_merges_folders() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        std::fs::create_dir(r.join("dest/sub")).unwrap();
        std::fs::write(r.join("dest/sub/keep.txt"), "k").unwrap();
        std::fs::write(r.join("dest/sub/b.txt"), "old").unwrap();
        let out = sync(Policy::Replace, |run| transfer(run, &[r.join("src/sub")], &r.join("dest"), true));
        assert_eq!(out.state, "done", "{}", out.error);
        assert_eq!(std::fs::read_to_string(r.join("dest/sub/b.txt")).unwrap(), "bb");
        assert!(r.join("dest/sub/keep.txt").exists());
        assert!(!r.join("src/sub").exists());
    }

    #[test]
    fn cancel_before_start() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        let job = register();
        cancel(job.id).unwrap();
        let out = run(job, "copy", Policy::Ask, quiet(), |run| {
            transfer(run, &[r.join("src")], &r.join("dest"), false)
        });
        assert_eq!(out.state, "cancelled");
        assert!(!r.join("dest/src").exists());
    }

    #[test]
    fn delete_counts_files() {
        let root = tempfile::tempdir().unwrap();
        let r = root.path();
        tree(r);
        let out = sync(Policy::Ask, |run| delete_paths(run, &[r.join("src")]));
        assert_eq!(out.state, "done");
        assert!(!r.join("src").exists());
    }
}
