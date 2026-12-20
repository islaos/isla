//! The walk over a ScannerCapabilities document: what parse_caps gathers.

use anyhow::{Result, bail};

use super::Caps;

pub(super) fn push_unique<T: PartialEq>(list: &mut Vec<T>, value: T) {
    if !list.contains(&value) {
        list.push(value);
    }
}

/// What `parse_caps` gathers while walking the document.
#[derive(Default)]
pub(super) struct Collect {
    caps: Caps,
    /// Local names of the open elements.
    pub(super) path: Vec<String>,
    format_ext: Vec<String>,
    format_plain: Vec<String>,
    platen_size: (u32, u32),
    adf_size: (u32, u32),
}

impl Collect {
    pub(super) fn start(&mut self, name: String) {
        match name.as_str() {
            "Platen" => push_unique(&mut self.caps.sources, "platen".to_owned()),
            "Adf" => push_unique(&mut self.caps.sources, "adf".to_owned()),
            _ => {}
        }
        self.path.push(name);
    }

    pub(super) fn text(&mut self, text: String) {
        let path = &self.path;
        let Some(leaf) = path.last() else { return };
        let under = |n: &str| path.iter().any(|p| p == n);
        let caps = &mut self.caps;
        match leaf.as_str() {
            "Version" if path.len() == 2 => caps.version = text,
            "MakeAndModel" if path.len() == 2 => caps.model = text,
            "ColorMode" => {
                if let Some(color) = color_name(&text) {
                    push_unique(&mut caps.colors, color.to_owned());
                }
            }
            "XResolution" if under("DiscreteResolution") => {
                if let Ok(n) = text.parse() {
                    push_unique(&mut caps.resolutions, n);
                }
            }
            "DocumentFormatExt" => push_unique(&mut self.format_ext, text),
            "DocumentFormat" => push_unique(&mut self.format_plain, text),
            "MaxWidth" | "MaxHeight" => {
                let size = if under("Platen") { &mut self.platen_size } else { &mut self.adf_size };
                grow(size, leaf == "MaxWidth", text.parse().unwrap_or(0));
            }
            _ => {}
        }
    }

    pub(super) fn finish(self) -> Result<Caps> {
        let mut caps = self.caps;
        caps.resolutions.sort_unstable();
        // Order colors the way a picker lists them.
        caps.colors.sort_by_key(|c| ["color", "gray", "bw"].iter().position(|x| x == c));
        let formats = if self.format_ext.is_empty() { self.format_plain } else { self.format_ext };
        caps.formats = formats.into_iter().filter(|f| f != "application/octet-stream").collect();
        (caps.max_width, caps.max_height) =
            if self.platen_size.0 > 0 { self.platen_size } else { self.adf_size };
        if caps.sources.is_empty() {
            bail!("not an eSCL ScannerCapabilities document");
        }
        Ok(caps)
    }
}

/// The picker's name for an eSCL ColorMode, if it is one isla offers.
pub(super) fn color_name(mode: &str) -> Option<&'static str> {
    match mode {
        "RGB24" | "RGB48" => Some("color"),
        "Grayscale8" | "Grayscale16" => Some("gray"),
        "BlackAndWhite1" => Some("bw"),
        _ => None,
    }
}

/// Raises the width (or height) of `size` to `n` when that is larger.
pub(super) fn grow(size: &mut (u32, u32), width: bool, n: u32) {
    if width {
        size.0 = size.0.max(n);
    } else {
        size.1 = size.1.max(n);
    }
}
