// What a drop removes from the kept listings.

/// What a drop removes: the copies of `folders`, of every folder in
/// `trees` (them included), read at or before `before`.
#[derive(Clone, Debug)]
pub struct Forget {
    pub remote: String,
    pub trees: Vec<String>,
    pub folders: Vec<String>,
    pub before: i64,
}

impl Forget {
    pub fn hits(&self, remote: &str, path: &str, read: i64) -> bool {
        remote == self.remote
            && read <= self.before
            && (self.folders.iter().any(|f| f == path)
                || self.trees.iter().any(|t| t.is_empty() || path == t || path.starts_with(&format!("{t}/"))))
    }
}
