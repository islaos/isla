//! `scanFinish`: turning a session's pages into one PDF or one image per
//! page in the chosen folder, never replacing an existing file.

use std::path::{Path, PathBuf};

use anyhow::{Context, Result, bail};
use serde_json::{Value, json};

use super::{pdf, session};
use crate::proto::Req;

pub(super) fn finish(req: &Req) -> Result<Value> {
    let id = session::session_id(req)?;
    let dir = PathBuf::from(req.str("dir")?);
    // A name, never a path.
    let name = req.str_or("name", "Scan").replace('/', "-");
    let name = if name.trim().is_empty() { "Scan".to_owned() } else { name.trim().to_owned() };
    let format = req.str_or("format", "pdf");
    let pages = session::pages(id)?;
    if pages.is_empty() {
        bail!("nothing was scanned");
    }
    let paths = save(&pages, &dir, &name, &format)?;
    session::discard(id);
    Ok(json!({ "paths": paths }))
}

fn save(pages: &[(PathBuf, u32)], dir: &Path, name: &str, format: &str) -> Result<Vec<String>> {
    let read = |path: &Path| std::fs::read(path).with_context(|| format!("reading {}", path.display()));
    let mut out = Vec::new();
    match format {
        "pdf" => {
            let jpegs = pages.iter().map(|(p, dpi)| Ok((read(p)?, *dpi))).collect::<Result<Vec<_>>>()?;
            out.push(write_new(dir, name, "pdf", &pdf::write(&jpegs)?)?);
        }
        "jpeg" | "png" => {
            for (i, (path, _)) in pages.iter().enumerate() {
                // One page keeps the plain name; several are numbered.
                let stem = if pages.len() == 1 { name.to_owned() } else { format!("{name}-{}", i + 1) };
                let jpeg = read(path)?;
                let saved = if format == "jpeg" {
                    write_new(dir, &stem, "jpg", &jpeg)?
                } else {
                    let image = image::load_from_memory(&jpeg).context("decoding a scanned page")?;
                    let mut png = std::io::Cursor::new(Vec::new());
                    image.write_to(&mut png, image::ImageFormat::Png)?;
                    write_new(dir, &stem, "png", &png.into_inner())?
                };
                out.push(saved);
            }
        }
        _ => bail!("unknown scan format `{format}`"),
    }
    Ok(out)
}

/// Writes `<stem>.<ext>` in `dir`, or `<stem> (2).<ext>` and on when the
/// name is taken; never replaces a file.
fn write_new(dir: &Path, stem: &str, ext: &str, bytes: &[u8]) -> Result<String> {
    use std::io::Write;
    for n in 1..10000 {
        let file = if n == 1 { format!("{stem}.{ext}") } else { format!("{stem} ({n}).{ext}") };
        let path = dir.join(file);
        match std::fs::OpenOptions::new().write(true).create_new(true).open(&path) {
            Ok(mut f) => {
                if let Err(error) = f.write_all(bytes) {
                    let _ = std::fs::remove_file(&path);
                    return Err(error).with_context(|| format!("writing {}", path.display()));
                }
                return Ok(path.to_string_lossy().into_owned());
            }
            Err(e) if e.kind() == std::io::ErrorKind::AlreadyExists => continue,
            Err(e) => return Err(e).with_context(|| format!("creating {}", path.display())),
        }
    }
    bail!("no free name for {stem}.{ext} in {}", dir.display())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::scan::run::encode_jpeg;

    fn jpeg() -> Vec<u8> {
        encode_jpeg(&image::DynamicImage::ImageRgb8(image::RgbImage::from_pixel(8, 6, image::Rgb([1, 2, 3]))))
            .unwrap()
    }

    #[test]
    fn saves_without_overwriting() {
        let cache = tempfile::tempdir().unwrap();
        let out = tempfile::tempdir().unwrap();
        let a = cache.path().join("1.jpg");
        let b = cache.path().join("2.jpg");
        std::fs::write(&a, jpeg()).unwrap();
        std::fs::write(&b, jpeg()).unwrap();
        let pages = vec![(a.clone(), 300), (b, 300)];
        let first = save(&pages, out.path(), "Doc", "pdf").unwrap();
        let second = save(&pages, out.path(), "Doc", "pdf").unwrap();
        assert!(first[0].ends_with("/Doc.pdf"));
        assert!(second[0].ends_with("/Doc (2).pdf"));
        let jpgs = save(&pages, out.path(), "Doc", "jpeg").unwrap();
        assert!(jpgs[0].ends_with("/Doc-1.jpg") && jpgs[1].ends_with("/Doc-2.jpg"));
        let png = save(&pages[..1], out.path(), "Doc", "png").unwrap();
        assert!(png[0].ends_with("/Doc.png"));
        assert!(std::fs::read(&png[0]).unwrap().starts_with(b"\x89PNG"));
        assert!(save(&pages, out.path(), "Doc", "tiff").is_err());
    }
}
