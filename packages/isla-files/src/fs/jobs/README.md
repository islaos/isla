# Jobs

Long file operations, one thread each, with progress, cancel and conflicts that wait for an answer.

`runner.rs` starts and ends a job, `registry.rs` knows the running ones, and `progress.rs` is the state the work reports to. A new operation is a function that takes a `Run`, started with `spawn`. On a name conflict the job waits until `resolve` arrives.

<!-- pages:start -->

## Small folders

- `archive/`: Archives as jobs: `extract` unpacks whatever libarchive reads (zip, tar with any filter, 7z, rar, iso, single compressed files) through a hidden staging folder, `compress` writes zip or tar.gz.
- `tests/`: Tests of conflicts, cancelling and moves.
- `transfer/`: Putting a source at its target: conflicts, merges and moves.

## Files

- `copy.rs`: Copying one tree with progress: symlinks as links, folders with their mode and times, regular files through copy_file_range or read and write.
- `mod.rs`: Long file operations (copy, move, trash, delete, restore, empty trash, and in `archive` extract and compress) as jobs: one thread each, `job` events with byte progress, cancel, and conflicts that wait for `resolve`; `remote` for jobs rclone does (`driveCopy`).
- `progress.rs`: `Run`, the state of one job while its thread runs: byte and file counters, throttled `job` events, the cancel check, and the wait for a conflict answer.
- `registry.rs`: The registry of running jobs: ids, the cancel flag, and the conflict answers (`Policy`) that `resolve` hands to a waiting job.
- `remote.rs`: Progress of jobs another program does (rclone for `driveCopy`): its reported counters, the cancel check and the job's results.
- `runner.rs`: Starting a job on its own thread and ending it: the first and last `job` events, the `Outcome`, and the trash watcher nudge.
- `tests.rs`: Tests for the copy, move and delete jobs: conflict policies, `resolve` from another thread, cancel, what a copy preserves, and a packed backup's `latest` link restored as its folder.
- `transfer.rs`: Copy and move jobs: planning the sources, settling conflicts at each target (skip, keep both, replace, merge folders), and moving by rename or by copy and delete across file systems.
- `trash_jobs.rs`: The trash, delete, restore and empty trash jobs, on top of the trash store in `fs::trash`.
- `tree.rs`: File tree primitives shared by the jobs: measuring a tree, deleting one with progress, a rename that never replaces, and a path's name.

<!-- pages:end -->
