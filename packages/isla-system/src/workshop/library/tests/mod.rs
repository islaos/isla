//! The library against real trees in a temp dir: every malicious item the
//! contract lists, the skipped names, the states, the item cap.

mod cases;
mod fixture;
mod libraries;

use std::ffi::CString;
use std::path::{Path, PathBuf};

use serde_json::Value;

use super::list;

/// A fresh temp dir, removed on drop.
struct Tree(PathBuf);

impl Tree {
    fn new(name: &str) -> Tree {
        let dir = std::env::temp_dir().join(format!("isla-workshop-{}-{name}", std::process::id()));
        let _ = std::fs::remove_dir_all(&dir);
        std::fs::create_dir_all(&dir).unwrap();
        Tree(dir)
    }

    fn write(&self, path: &str, bytes: &[u8]) -> PathBuf {
        let path = self.0.join(path);
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        std::fs::write(&path, bytes).unwrap();
        path
    }
}

impl Drop for Tree {
    fn drop(&mut self) {
        let _ = std::fs::remove_dir_all(&self.0);
    }
}

fn fifo(path: &Path) {
    std::fs::create_dir_all(path.parent().unwrap()).unwrap();
    let name = CString::new(path.to_str().unwrap()).unwrap();
    // SAFETY: a valid C string.
    assert_eq!(unsafe { libc::mkfifo(name.as_ptr(), 0o600) }, 0);
}

const C: &str = "lib/steamapps/workshop/content/431960";

fn video(file: &str) -> String {
    format!(r#"{{"type":"Video","file":"{file}","title":"T","tags":["Nature"],"contentrating":"Everyone"}}"#)
}

/// (id, reason) in id order, whatever order the reply sorted them in.
fn reasons(reply: &Value) -> Vec<(String, String)> {
    let items = reply["items"].as_array().unwrap();
    let mut out: Vec<(String, String)> = items
        .iter()
        .map(|i| (i["id"].as_str().unwrap().into(), i["reason"].as_str().unwrap().into()))
        .collect();
    out.sort_by_key(|(id, _)| id.parse::<u64>().unwrap());
    out
}

fn by_id<'a>(reply: &'a Value, id: &str) -> &'a Value {
    reply["items"].as_array().unwrap().iter().find(|i| i["id"] == id).unwrap()
}
