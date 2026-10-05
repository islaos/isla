//! What one scan asks for and the eSCL ScanSettings document that says it.

use std::fmt::{Display, Write};

/// What one scan asks for.
pub struct Settings<'a> {
    pub version: &'a str,
    pub preview: bool,
    pub photo: bool,
    /// `color`, `gray` or `bw`.
    pub color: &'a str,
    pub resolution: u32,
    /// Full platen, in 300ths of an inch.
    pub width: u32,
    pub height: u32,
}

const HEAD: &str = concat!(
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n",
    "<scan:ScanSettings xmlns:scan=\"http://schemas.hp.com/imaging/escl/2011/05/03\"",
    " xmlns:pwg=\"http://www.pwg.org/schemas/2010/12/sm\">\n",
);

/// ScanSettings for a JPEG page from the platen.
pub fn settings_xml(s: &Settings) -> String {
    let intent = if s.preview {
        "Preview"
    } else if s.photo {
        "Photo"
    } else {
        "Document"
    };
    let mode = match s.color {
        "gray" => "Grayscale8",
        "bw" => "BlackAndWhite1",
        _ => "RGB24",
    };
    let version = if s.version.is_empty() { "2.63" } else { s.version };
    let mut out = String::from(HEAD);
    element(&mut out, 1, "pwg:Version", version);
    element(&mut out, 1, "scan:Intent", intent);
    out.push_str("  <pwg:ScanRegions>\n    <pwg:ScanRegion>\n");
    element(&mut out, 3, "pwg:ContentRegionUnits", "escl:ThreeHundredthsOfInches");
    element(&mut out, 3, "pwg:XOffset", 0);
    element(&mut out, 3, "pwg:YOffset", 0);
    element(&mut out, 3, "pwg:Width", s.width);
    element(&mut out, 3, "pwg:Height", s.height);
    out.push_str("    </pwg:ScanRegion>\n  </pwg:ScanRegions>\n");
    element(&mut out, 1, "pwg:DocumentFormat", "image/jpeg");
    element(&mut out, 1, "scan:DocumentFormatExt", "image/jpeg");
    element(&mut out, 1, "pwg:InputSource", "Platen");
    element(&mut out, 1, "scan:XResolution", s.resolution);
    element(&mut out, 1, "scan:YResolution", s.resolution);
    element(&mut out, 1, "scan:ColorMode", mode);
    out.push_str("</scan:ScanSettings>\n");
    out
}

/// One `<tag>value</tag>` line, indented two spaces per `depth`.
fn element(out: &mut String, depth: usize, tag: &str, value: impl Display) {
    let _ = writeln!(out, "{:indent$}<{tag}>{value}</{tag}>", "", indent = depth * 2);
}
