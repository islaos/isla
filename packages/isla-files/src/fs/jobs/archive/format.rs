//! Archive formats and names: what `compress` writes, the file name it
//! gets, the folder an archive unpacks into, and bare compressed files.

use anyhow::{Result, bail};

use crate::fs::names;

/// What `compress` writes.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Format {
    Zip,
    TarGz,
    #[cfg(test)]
    TarXz,
    #[cfg(test)]
    TarZst,
    #[cfg(test)]
    TarBz2,
    #[cfg(test)]
    SevenZip,
    /// A single file through gzip, no container.
    #[cfg(test)]
    RawGz,
    /// Zip with traditional PKWARE encryption, password "secret".
    #[cfg(test)]
    ZipCrypt,
}

impl Format {
    pub fn parse(text: &str) -> Result<Format> {
        Ok(match text {
            "zip" => Format::Zip,
            "tar.gz" => Format::TarGz,
            other => bail!("unknown archive format `{other}`"),
        })
    }

    pub(super) fn ext(self) -> &'static str {
        match self {
            Format::Zip => ".zip",
            Format::TarGz => ".tar.gz",
            #[cfg(test)]
            Format::TarXz => ".tar.xz",
            #[cfg(test)]
            Format::TarZst => ".tar.zst",
            #[cfg(test)]
            Format::TarBz2 => ".tar.bz2",
            #[cfg(test)]
            Format::SevenZip => ".7z",
            #[cfg(test)]
            Format::RawGz => ".gz",
            #[cfg(test)]
            Format::ZipCrypt => ".zip",
        }
    }
}

/// The archive's file name: `name` with the format's extension.
pub(super) fn archive_name(name: &str, format: Format) -> String {
    let ext = format.ext();
    if name.to_ascii_lowercase().ends_with(ext) && name.len() > ext.len() {
        name.to_owned()
    } else {
        format!("{name}{ext}")
    }
}

/// Names that are a single compressed file rather than an archive.
pub(super) fn bare_compressed(name: &str) -> bool {
    let lower = name.to_ascii_lowercase();
    let compressed =
        [".gz", ".xz", ".zst", ".bz2", ".lz4", ".lzma", ".z"].iter().any(|ext| lower.ends_with(ext));
    compressed && !lower.trim_end_matches(|c| c != '.').trim_end_matches('.').ends_with(".tar")
}

/// The archive's name without its extensions, for the folder it unpacks
/// into ("photos.tar.gz" is "photos").
pub(super) fn folder_name(archive: &str) -> String {
    let (stem, _) = names::split_ext(archive, false);
    let stem = stem.trim();
    if stem.is_empty() || stem == "." || stem == ".." { "Archive".into() } else { stem.into() }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn names() {
        assert_eq!(folder_name("photos.tar.gz"), "photos");
        assert_eq!(folder_name("a.zip"), "a");
        assert_eq!(folder_name("x.tgz"), "x");
        assert_eq!(archive_name("Archive", Format::TarGz), "Archive.tar.gz");
        assert_eq!(archive_name("a.zip", Format::Zip), "a.zip");
        assert!(bare_compressed("notes.txt.gz"));
        assert!(!bare_compressed("src.tar.gz"));
        assert!(!bare_compressed("src.zip"));
    }
}
