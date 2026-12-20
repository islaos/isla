// A folder's kept listing.

use super::*;

/// A folder's listing as kept: when it was read (unix time), when it was
/// last used (a counter), and its items.
#[derive(Serialize, Deserialize, Clone, Debug, PartialEq)]
pub struct Kept {
    pub read: i64,
    pub used: u64,
    pub items: Vec<Item>,
}
