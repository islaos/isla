//! The freedesktop Trash specification 1.0: the home trash for files on its
//! own file system, `$topdir/.Trash/$uid` or `$topdir/.Trash-$uid` on
//! other mounts. Listing (`trash:`), restore targets, delete forever.

mod beneath;
mod dirs;
mod fd_restore;
mod info;
mod listing;
mod put;
mod restore;
#[cfg(test)]
mod tests;

pub use dirs::home_trash;
pub use listing::{count, items, leftovers, list, watch_dirs};
pub use put::trash;
pub use restore::{forget, restore_beneath, restore_target};
