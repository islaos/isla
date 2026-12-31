//! Which i2c bus belongs to which connected screen: the connector's `ddc` or
//! `i2c-N` links, and for drivers without them (NVIDIA) the EDID on the
//! GPU's own buses.

use std::fs;
use std::path::{Path, PathBuf};

struct Connector {
    edid: Vec<u8>,
    /// The buses sysfs ties to this connector; empty when the driver does not.
    buses: Vec<String>,
    /// The GPU's device directory.
    gpu: Option<PathBuf>,
}

/// The EDID of the connected screen on `bus`, None when it has none.
/// `read_edid` asks the bus itself, and runs only for a bus on the GPU of a
/// connector without links.
pub fn edid_of(sys: &Path, bus: u64, read_edid: impl FnOnce() -> Option<[u8; 128]>) -> Option<Vec<u8>> {
    let name = format!("i2c-{bus}");
    let mut screens = connected(&sys.join("class/drm"));
    if let Some(at) = screens.iter().position(|screen| screen.buses.contains(&name)) {
        return Some(screens.swap_remove(at).edid);
    }
    let adapter = fs::canonicalize(sys.join("bus/i2c/devices").join(&name)).ok()?;
    let parent = adapter.parent()?;
    screens.retain(|screen| screen.buses.is_empty() && screen.gpu.as_deref() == Some(parent));
    if screens.is_empty() {
        return None;
    }
    let block = read_edid()?;
    screens.into_iter().map(|screen| screen.edid).find(|edid| edid.starts_with(&block))
}

fn connected(drm: &Path) -> Vec<Connector> {
    let Ok(entries) = fs::read_dir(drm) else { return Vec::new() };
    entries.flatten().filter_map(|entry| connector(drm, &entry.path())).collect()
}

fn connector(drm: &Path, dir: &Path) -> Option<Connector> {
    let (card, _) = dir.file_name()?.to_str()?.split_once('-')?;
    if fs::read_to_string(dir.join("status")).ok()?.trim() != "connected" {
        return None;
    }
    let edid = fs::read(dir.join("edid")).ok().filter(|edid| edid.len() >= 128)?;
    Some(Connector { edid, buses: links(dir), gpu: fs::canonicalize(drm.join(card).join("device")).ok() })
}

fn links(dir: &Path) -> Vec<String> {
    let ddc = fs::read_link(dir.join("ddc")).ok();
    let ddc = ddc.and_then(|target| Some(target.file_name()?.to_str()?.to_string()));
    let children = fs::read_dir(dir).into_iter().flatten().flatten();
    let children = children.filter_map(|entry| entry.file_name().into_string().ok());
    children.filter(|name| name.starts_with("i2c-")).chain(ddc).collect()
}

/// The three letters of the EDID's manufacturer id.
pub fn manufacturer(edid: &[u8]) -> Option<String> {
    let id = u16::from_be_bytes([*edid.get(8)?, *edid.get(9)?]);
    [10, 5, 0].iter().map(|shift| letter((id >> shift) & 31)).collect()
}

fn letter(code: u16) -> Option<char> {
    (1..=26).contains(&code).then(|| char::from(b'A' + code as u8 - 1))
}
