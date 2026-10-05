//! A minimal PDF writer for scanned pages: one page per JPEG, embedded as
//! is (`/DCTDecode`), sized from its pixels and the scan resolution.

use std::fmt::Write as _;

use anyhow::{Result, bail};

/// Width, height and component count from a JPEG's start-of-frame marker.
pub fn jpeg_info(jpeg: &[u8]) -> Result<(u32, u32, u8)> {
    if !jpeg.starts_with(&[0xFF, 0xD8]) {
        bail!("not a JPEG");
    }
    let mut pos = 2;
    while pos + 4 <= jpeg.len() {
        if jpeg[pos] != 0xFF {
            bail!("corrupt JPEG");
        }
        let marker = jpeg[pos + 1];
        // Fill bytes, then markers without a length.
        if marker == 0xFF {
            pos += 1;
            continue;
        }
        if marker == 0x01 || (0xD0..=0xD9).contains(&marker) {
            pos += 2;
            continue;
        }
        let len = u16::from_be_bytes([jpeg[pos + 2], jpeg[pos + 3]]) as usize;
        // SOF0..SOF15, except DHT (C4), JPG (C8) and DAC (CC).
        let sof = (0xC0..=0xCF).contains(&marker) && !matches!(marker, 0xC4 | 0xC8 | 0xCC);
        if sof {
            let Some(frame) = jpeg.get(pos + 4..pos + 10) else { bail!("truncated JPEG") };
            let height = u16::from_be_bytes([frame[1], frame[2]]) as u32;
            let width = u16::from_be_bytes([frame[3], frame[4]]) as u32;
            if width == 0 || height == 0 {
                bail!("JPEG without dimensions");
            }
            return Ok((width, height, frame[5]));
        }
        pos += 2 + len;
    }
    bail!("JPEG without a frame header")
}

/// One PDF with a page per `(jpeg, dpi)`.
pub fn write(pages: &[(Vec<u8>, u32)]) -> Result<Vec<u8>> {
    if pages.is_empty() {
        bail!("no pages");
    }
    let mut out: Vec<u8> = b"%PDF-1.4\n%\xE2\xE3\xCF\xD3\n".to_vec();
    // Objects: 1 catalog, 2 page tree, then page, image, content per page.
    let count = 2 + 3 * pages.len();
    let mut offsets = vec![0usize; count + 1];
    let page_id = |i: usize| 3 + 3 * i;

    offsets[1] = out.len();
    out.extend_from_slice(b"1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n");
    offsets[2] = out.len();
    let kids: Vec<String> = (0..pages.len()).map(|i| format!("{} 0 R", page_id(i))).collect();
    let tree =
        format!("2 0 obj\n<< /Type /Pages /Kids [{}] /Count {} >>\nendobj\n", kids.join(" "), pages.len());
    out.extend_from_slice(tree.as_bytes());

    for (i, (jpeg, dpi)) in pages.iter().enumerate() {
        let (width, height, components) = jpeg_info(jpeg)?;
        let dpi = if *dpi == 0 { 300 } else { *dpi } as f64;
        let (w, h) = (width as f64 * 72.0 / dpi, height as f64 * 72.0 / dpi);
        let (page, image, content) = (page_id(i), page_id(i) + 1, page_id(i) + 2);

        offsets[page] = out.len();
        let obj = format!(
            "{page} 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 {w:.2} {h:.2}] \
             /Resources << /XObject << /Im0 {image} 0 R >> >> /Contents {content} 0 R >>\nendobj\n"
        );
        out.extend_from_slice(obj.as_bytes());

        offsets[image] = out.len();
        let space = match components {
            1 => "/DeviceGray",
            4 => "/DeviceCMYK",
            _ => "/DeviceRGB",
        };
        let head = format!(
            "{image} 0 obj\n<< /Type /XObject /Subtype /Image /Width {width} /Height {height} \
             /ColorSpace {space} /BitsPerComponent 8 /Filter /DCTDecode /Length {} >>\nstream\n",
            jpeg.len()
        );
        out.extend_from_slice(head.as_bytes());
        out.extend_from_slice(jpeg);
        out.extend_from_slice(b"\nendstream\nendobj\n");

        offsets[content] = out.len();
        let ops = format!("q {w:.2} 0 0 {h:.2} 0 0 cm /Im0 Do Q");
        let obj = format!("{content} 0 obj\n<< /Length {} >>\nstream\n{ops}\nendstream\nendobj\n", ops.len());
        out.extend_from_slice(obj.as_bytes());
    }

    let xref = out.len();
    let mut table = format!("xref\n0 {}\n0000000000 65535 f \n", count + 1);
    for offset in &offsets[1..] {
        // Every entry is exactly 20 bytes, line end included.
        let _ = writeln!(table, "{offset:010} 00000 n ");
    }
    let _ = write!(table, "trailer\n<< /Size {} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n", count + 1);
    out.extend_from_slice(table.as_bytes());
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn jpeg(width: u32, height: u32, gray: bool) -> Vec<u8> {
        let mut buf = Vec::new();
        let mut encoder = image::codecs::jpeg::JpegEncoder::new_with_quality(&mut buf, 80);
        if gray {
            encoder.encode_image(&image::GrayImage::from_pixel(width, height, image::Luma([128]))).unwrap();
        } else {
            encoder
                .encode_image(&image::RgbImage::from_pixel(width, height, image::Rgb([200, 10, 10])))
                .unwrap();
        }
        buf
    }

    #[test]
    fn reads_jpeg_frames() {
        assert_eq!(jpeg_info(&jpeg(17, 9, false)).unwrap(), (17, 9, 3));
        assert_eq!(jpeg_info(&jpeg(4, 5, true)).unwrap(), (4, 5, 1));
        assert!(jpeg_info(b"\x89PNG").is_err());
    }

    #[test]
    fn writes_a_valid_pdf() {
        let pages = vec![(jpeg(150, 300, false), 150), (jpeg(75, 75, true), 75)];
        let pdf = write(&pages).unwrap();
        assert!(pdf.starts_with(b"%PDF-1.4\n"));
        assert!(pdf.ends_with(b"%%EOF\n"));
        let text = String::from_utf8_lossy(&pdf).into_owned();
        assert!(text.contains("/Count 2"));
        assert_eq!(text.matches("/Type /Page ").count(), 2);
        // 150 px at 150 dpi is one inch.
        assert!(text.contains("/MediaBox [0 0 72.00 144.00]"));
        assert!(text.contains("/ColorSpace /DeviceGray"));

        // startxref points at the table, and every entry at its object.
        let start: usize =
            text.rsplit("startxref\n").next().unwrap().lines().next().unwrap().parse().unwrap();
        assert!(pdf[start..].starts_with(b"xref\n0 9\n"));
        // The table is ASCII; slice the bytes, not the lossy text, whose
        // offsets shift wherever image data was replaced.
        let table = std::str::from_utf8(&pdf[start..]).unwrap();
        let entries: Vec<&str> = table.lines().skip(3).take(8).collect();
        for (i, entry) in entries.iter().enumerate() {
            assert_eq!(entry.len(), 19, "entry {entry:?}");
            let offset: usize = entry[..10].parse().unwrap();
            let expected = format!("{} 0 obj", i + 1);
            assert!(pdf[offset..].starts_with(expected.as_bytes()), "object {} at {offset}", i + 1);
        }
        assert!(text.contains("trailer\n<< /Size 9 /Root 1 0 R >>"));

        // poppler is the real judge when it is around.
        let has_pdfinfo = std::env::split_paths(&std::env::var_os("PATH").unwrap_or_default())
            .any(|d| d.join("pdfinfo").is_file());
        if has_pdfinfo {
            let dir = tempfile::tempdir().unwrap();
            let file = dir.path().join("scan.pdf");
            std::fs::write(&file, &pdf).unwrap();
            let out = std::process::Command::new("pdfinfo").arg(&file).output().unwrap();
            let info = String::from_utf8_lossy(&out.stdout);
            assert!(out.status.success(), "pdfinfo: {}", String::from_utf8_lossy(&out.stderr));
            assert!(info.lines().any(|l| l.starts_with("Pages:") && l.trim_end().ends_with(" 2")), "{info}");
            assert!(!String::from_utf8_lossy(&out.stderr).contains("Error"));
        }
    }
}
