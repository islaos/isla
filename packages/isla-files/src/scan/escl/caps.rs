//! Reading eSCL XML: ScannerCapabilities into `Caps`, and single values
//! such as the ScannerStatus state.

use anyhow::{Context, Result, bail};
use quick_xml::Reader;
use quick_xml::events::Event;

#[derive(Clone, Debug, Default, PartialEq)]
pub struct Caps {
    pub version: String,
    pub model: String,
    pub sources: Vec<String>,
    pub colors: Vec<String>,
    pub resolutions: Vec<u32>,
    pub formats: Vec<String>,
    pub max_width: u32,
    pub max_height: u32,
}

fn push_unique<T: PartialEq>(list: &mut Vec<T>, value: T) {
    if !list.contains(&value) {
        list.push(value);
    }
}

/// Parses ScannerCapabilities by local names, so whatever prefixes the
/// device binds its namespaces to do not matter.
pub fn parse_caps(xml: &str) -> Result<Caps> {
    let mut reader = Reader::from_str(xml);
    reader.config_mut().trim_text(true);
    let mut collect = Collect::default();
    loop {
        match reader.read_event().context("reading scanner capabilities")? {
            Event::Start(e) => collect.start(String::from_utf8_lossy(e.local_name().as_ref()).into_owned()),
            Event::End(_) => {
                collect.path.pop();
            }
            Event::Text(t) => {
                collect.text(t.unescape().context("reading scanner capabilities")?.trim().to_owned());
            }
            Event::Eof => break,
            _ => {}
        }
    }
    collect.finish()
}

/// What `parse_caps` gathers while walking the document.
#[derive(Default)]
struct Collect {
    caps: Caps,
    /// Local names of the open elements.
    path: Vec<String>,
    format_ext: Vec<String>,
    format_plain: Vec<String>,
    platen_size: (u32, u32),
    adf_size: (u32, u32),
}

impl Collect {
    fn start(&mut self, name: String) {
        match name.as_str() {
            "Platen" => push_unique(&mut self.caps.sources, "platen".to_owned()),
            "Adf" => push_unique(&mut self.caps.sources, "adf".to_owned()),
            _ => {}
        }
        self.path.push(name);
    }

    fn text(&mut self, text: String) {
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

    fn finish(self) -> Result<Caps> {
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
fn color_name(mode: &str) -> Option<&'static str> {
    match mode {
        "RGB24" | "RGB48" => Some("color"),
        "Grayscale8" | "Grayscale16" => Some("gray"),
        "BlackAndWhite1" => Some("bw"),
        _ => None,
    }
}

/// Raises the width (or height) of `size` to `n` when that is larger.
fn grow(size: &mut (u32, u32), width: bool, n: u32) {
    if width {
        size.0 = size.0.max(n);
    } else {
        size.1 = size.1.max(n);
    }
}

/// The text of the first element named `local` (any prefix), or "".
pub fn first_text(xml: &str, local: &str) -> String {
    let mut reader = Reader::from_str(xml);
    reader.config_mut().trim_text(true);
    let mut inside = false;
    loop {
        match reader.read_event() {
            Ok(Event::Start(e)) => inside = e.local_name().as_ref() == local.as_bytes(),
            Ok(Event::Text(t)) if inside => {
                return t.unescape().map(|s| s.trim().to_owned()).unwrap_or_default();
            }
            Ok(Event::End(_)) => inside = false,
            Ok(Event::Eof) | Err(_) => return String::new(),
            _ => {}
        }
    }
}
