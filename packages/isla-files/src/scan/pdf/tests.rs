// Tests of pdf.

use super::*;

fn jpeg(width: u32, height: u32, gray: bool) -> Vec<u8> {
    let mut buf = Vec::new();
    let mut encoder = image::codecs::jpeg::JpegEncoder::new_with_quality(&mut buf, 80);
    if gray {
        encoder.encode_image(&image::GrayImage::from_pixel(width, height, image::Luma([128]))).unwrap();
    } else {
        encoder.encode_image(&image::RgbImage::from_pixel(width, height, image::Rgb([200, 10, 10]))).unwrap();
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
    let start: usize = text.rsplit("startxref\n").next().unwrap().lines().next().unwrap().parse().unwrap();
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
