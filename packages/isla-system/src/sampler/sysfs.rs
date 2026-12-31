//! Files kept open and re-read in place (`/proc` and `/sys` values), and
//! the hwmon lookup by name.

use std::fs::{self, File};
use std::os::unix::fs::FileExt;
use std::path::{Path, PathBuf};

/// An open file re-read from offset 0 into a buffer it keeps, so a sample
/// costs a `pread` and no allocation.
pub struct Kept {
    file: File,
    buf: Vec<u8>,
}

impl Kept {
    pub fn open(path: impl AsRef<Path>) -> Option<Kept> {
        File::open(path).ok().map(|file| Kept { file, buf: Vec::new() })
    }

    /// The whole file as it is now.
    pub fn read(&mut self) -> Option<&str> {
        let mut len = 0;
        loop {
            if len == self.buf.len() {
                self.buf.resize((len * 2).max(4096), 0);
            }
            let n = self.file.read_at(&mut self.buf[len..], len as u64).ok()?;
            if n == 0 {
                break;
            }
            len += n;
        }
        std::str::from_utf8(&self.buf[..len]).ok()
    }

    /// A file holding one number.
    pub fn number(&mut self) -> Option<f64> {
        self.read()?.trim().parse().ok()
    }
}

/// Opens `path` into `slot` the first time, then hands out the kept file.
pub fn kept<'a>(slot: &'a mut Option<Kept>, path: &str) -> Option<&'a mut Kept> {
    if slot.is_none() {
        *slot = Kept::open(path);
    }
    slot.as_mut()
}

/// The hwmon directories whose `name` is `name`, in order.
pub fn hwmons(name: &str) -> Vec<PathBuf> {
    let Ok(dir) = fs::read_dir("/sys/class/hwmon") else { return Vec::new() };
    let mut found: Vec<PathBuf> = dir
        .flatten()
        .map(|entry| entry.path())
        .filter(|path| fs::read_to_string(path.join("name")).is_ok_and(|n| n.trim() == name))
        .collect();
    found.sort();
    found
}

/// The `tempN_input` files of a hwmon whose `tempN_label` passes `keep`
/// (a missing label is passed as "").
pub fn temp_inputs(dir: &Path, keep: impl Fn(&str) -> bool) -> Vec<Kept> {
    let Ok(entries) = fs::read_dir(dir) else { return Vec::new() };
    let mut names: Vec<String> = entries
        .flatten()
        .filter_map(|entry| entry.file_name().into_string().ok())
        .filter(|name| name.starts_with("temp") && name.ends_with("_input"))
        .collect();
    names.sort();
    names
        .iter()
        .filter(|input| {
            let label = dir.join(input.replace("_input", "_label"));
            keep(fs::read_to_string(label).unwrap_or_default().trim())
        })
        .filter_map(|input| Kept::open(dir.join(input)))
        .collect()
}

/// Every hwmon's `fanN_input` files, in order, each with its label or
/// `fanN`.
pub fn fan_inputs() -> Vec<(String, Kept)> {
    let Ok(dir) = fs::read_dir("/sys/class/hwmon") else { return Vec::new() };
    let mut dirs: Vec<PathBuf> = dir.flatten().map(|entry| entry.path()).collect();
    dirs.sort();
    dirs.iter().flat_map(|dir| fans_of(dir)).collect()
}

fn fans_of(dir: &Path) -> Vec<(String, Kept)> {
    let Ok(entries) = fs::read_dir(dir) else { return Vec::new() };
    let mut numbers: Vec<u32> = entries
        .flatten()
        .filter_map(|entry| {
            entry.file_name().to_str()?.strip_prefix("fan")?.strip_suffix("_input")?.parse().ok()
        })
        .collect();
    numbers.sort_unstable();
    let fan = |n: u32| {
        let label = fs::read_to_string(dir.join(format!("fan{n}_label"))).unwrap_or_default();
        let name = if label.trim().is_empty() { format!("fan{n}") } else { label.trim().to_owned() };
        Some((name, Kept::open(dir.join(format!("fan{n}_input")))?))
    };
    numbers.into_iter().filter_map(fan).collect()
}

/// Millidegrees Celsius to degrees.
pub fn celsius(kept: &mut Kept) -> Option<f64> {
    kept.number().map(|milli| milli / 1000.0)
}
