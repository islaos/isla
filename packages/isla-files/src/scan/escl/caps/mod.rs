//! Reading eSCL XML: ScannerCapabilities into `Caps`, and single values
//! such as the ScannerStatus state.

use anyhow::{Context, Result};
use quick_xml::Reader;
use quick_xml::events::Event;

mod collect;
use collect::Collect;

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
