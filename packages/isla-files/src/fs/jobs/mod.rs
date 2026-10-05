//! Long file operations (copy, move, trash, delete, restore, empty trash,
//! and in `archive` extract and compress) as jobs: one thread each, `job`
//! events with byte progress, cancel, and conflicts that wait for
//! `resolve`. PROTOCOL.md, "Operations" and "Archives".

pub mod archive;
mod copy;
mod progress;
mod registry;
mod runner;
#[cfg(test)]
mod tests;
mod transfer;
mod trash_jobs;
mod tree;

pub use progress::Run;
pub use registry::{Policy, cancel, resolve};
pub use runner::spawn;
pub use transfer::transfer;
pub use trash_jobs::{delete_paths, empty_trash, restore_paths, trash_paths};
pub use tree::{measure, rename_noreplace};

use transfer::place;
use tree::{name_of, remove_tree};

#[cfg(test)]
use registry::register;
#[cfg(test)]
use runner::{Outcome, Sink, run};
