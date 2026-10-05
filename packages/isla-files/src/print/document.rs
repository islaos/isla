//! The bytes a file is printed as: printable formats pass through, other
//! images become PNG, office documents become PDF through LibreOffice.

use std::path::{Path, PathBuf};

use anyhow::{Context, Result, anyhow, bail};

const OFFICE: &[&str] = &["odt", "docx", "ods", "xlsx", "odp", "pptx", "doc", "xls", "ppt", "rtf"];

/// The bytes CUPS gets and their format. PDF, JPEG, PNG and text go as
/// they are; images CUPS may not read become PNG; office documents become
/// PDF through LibreOffice.
pub(super) fn document(path: &Path) -> Result<(Vec<u8>, &'static str)> {
    let name = path.file_name().map(|n| n.to_string_lossy().into_owned()).unwrap_or_default();
    let ext = name.rsplit_once('.').map(|(_, e)| e.to_ascii_lowercase()).unwrap_or_default();
    let read = || std::fs::read(path).with_context(|| format!("reading {}", path.display()));
    match ext.as_str() {
        "pdf" => return Ok((read()?, "application/pdf")),
        "jpg" | "jpeg" => return Ok((read()?, "image/jpeg")),
        "png" => return Ok((read()?, "image/png")),
        "gif" | "webp" | "bmp" | "tif" | "tiff" => {
            let image = image::load_from_memory(&read()?).with_context(|| format!("decoding {name}"))?;
            let mut png = std::io::Cursor::new(Vec::new());
            image.write_to(&mut png, image::ImageFormat::Png).context("converting to PNG")?;
            return Ok((png.into_inner(), "image/png"));
        }
        e if OFFICE.contains(&e) => return Ok((office_to_pdf(path)?, "application/pdf")),
        _ => {}
    }
    let mime = crate::entry::mime_of(&name, false);
    if matches!(crate::entry::kind_of(&name, &mime, false, false), "text" | "code") {
        return Ok((read()?, "text/plain"));
    }
    bail!("cannot print {mime} files")
}

fn office_to_pdf(path: &Path) -> Result<Vec<u8>> {
    let soffice = ["soffice", "libreoffice"].iter().find_map(|bin| which(bin)).ok_or_else(|| {
        anyhow!("printing office documents needs LibreOffice (soffice), which is not installed")
    })?;
    let tmp = std::env::temp_dir().join(format!(
        "isla-files-print-{}-{}",
        std::process::id(),
        crate::proto::next_id()
    ));
    std::fs::create_dir_all(&tmp)?;
    let result = (|| {
        // A private profile: a running LibreOffice would otherwise take the
        // conversion over and return before the file exists.
        let profile = format!("-env:UserInstallation=file://{}", tmp.join("profile").display());
        let status = std::process::Command::new(soffice)
            .args([&profile, "--headless", "--convert-to", "pdf", "--outdir"])
            .arg(&tmp)
            .arg(path)
            .stdin(std::process::Stdio::null())
            .stdout(std::process::Stdio::null())
            .status()
            .context("running soffice")?;
        if !status.success() {
            bail!("soffice could not convert {}", path.display());
        }
        let stem = path.file_stem().unwrap_or_default();
        std::fs::read(tmp.join(stem).with_extension("pdf")).context("soffice produced no PDF")
    })();
    let _ = std::fs::remove_dir_all(&tmp);
    result
}

fn which(bin: &str) -> Option<PathBuf> {
    std::env::split_paths(&std::env::var_os("PATH")?).map(|d| d.join(bin)).find(|p| p.is_file())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn documents() {
        let dir = tempfile::tempdir().unwrap();
        let gif = dir.path().join("a.gif");
        image::RgbImage::new(2, 2).save(&gif).unwrap();
        let (png, format) = document(&gif).unwrap();
        assert_eq!(format, "image/png");
        assert!(png.starts_with(b"\x89PNG"));
        let text = dir.path().join("notes.md");
        std::fs::write(&text, "hi").unwrap();
        assert_eq!(document(&text).unwrap().1, "text/plain");
        let bin = dir.path().join("a.bin");
        std::fs::write(&bin, "x").unwrap();
        assert!(document(&bin).is_err());
    }
}
