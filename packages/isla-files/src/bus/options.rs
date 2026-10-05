//! The FileChooser portal's option and result dicts, the request modes, and
//! the small readers over them (byte paths, the filter list).

use zbus::zvariant::{DeserializeDict, SerializeDict, Type};

/// One `(name, [(kind, pattern)])` filter: kind 0 is a glob, 1 a MIME type.
pub(super) type Filter = (String, Vec<(u32, String)>);
/// `(id, label, [(choice id, label)], initial)`; an empty list is a
/// checkbox ("true"/"false").
pub(super) type Choice = (String, String, Vec<(String, String)>, String);

/// Every option OpenFile, SaveFile and SaveFiles take; each ignores the
/// ones that are not its own.
#[derive(DeserializeDict, Type, Debug, Default)]
#[zvariant(signature = "dict")]
pub(super) struct Options {
    pub(super) accept_label: Option<String>,
    pub(super) multiple: Option<bool>,
    pub(super) directory: Option<bool>,
    pub(super) filters: Option<Vec<Filter>>,
    pub(super) current_filter: Option<Filter>,
    pub(super) choices: Option<Vec<Choice>>,
    pub(super) current_name: Option<String>,
    pub(super) current_folder: Option<Vec<u8>>,
    pub(super) current_file: Option<Vec<u8>>,
    pub(super) files: Option<Vec<Vec<u8>>>,
}

#[derive(SerializeDict, Type, Debug, Default)]
#[zvariant(signature = "dict")]
pub(super) struct Results {
    pub(super) uris: Option<Vec<String>>,
    pub(super) choices: Option<Vec<(String, String)>>,
    pub(super) current_filter: Option<Filter>,
}

#[derive(Clone, Copy, PartialEq)]
pub(super) enum Mode {
    Open,
    Save,
    SaveFiles,
}

impl Mode {
    pub(super) fn name(self) -> &'static str {
        match self {
            Mode::Open => "open",
            Mode::Save => "save",
            Mode::SaveFiles => "saveFiles",
        }
    }
}

/// A NUL-terminated byte path from the portal, as a string ("" for none).
pub(super) fn byte_path(bytes: &Option<Vec<u8>>) -> String {
    let Some(bytes) = bytes else { return String::new() };
    let end = bytes.iter().position(|&b| b == 0).unwrap_or(bytes.len());
    String::from_utf8_lossy(&bytes[..end]).into_owned()
}

/// The filters to offer: the app's, plus its current filter when that is
/// not one of them (the portal allows it).
pub(super) fn filter_list(options: &Options) -> Vec<Filter> {
    let mut filters = options.filters.clone().unwrap_or_default();
    if let Some(current) = &options.current_filter
        && !filters.contains(current)
    {
        filters.push(current.clone());
    }
    filters
}
