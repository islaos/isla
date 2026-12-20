// Tests of video and PDF thumbnails.

use super::*;

/// A 2 s clip of ffmpeg's test source, `size` WxH, encoded with `codec`.
fn clip(path: &Path, size: &str, codec: &[&str]) {
    let source = format!("testsrc2=s={size}:r=10:d=2");
    let status = std::process::Command::new("ffmpeg")
        .args(["-v", "error", "-y", "-f", "lavfi", "-i", &source, "-f", "lavfi", "-i", "sine=d=2"])
        .args(codec)
        .arg(path)
        .status()
        .unwrap();
    assert!(status.success(), "making {}", path.display());
}

#[test]
#[ignore = "needs bubblewrap, user namespaces and ffmpeg: the isla-files-sandbox check"]
fn video_thumbnails_in_the_sandbox() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let h264: &[&str] = &["-c:v", "libx264", "-pix_fmt", "yuv420p", "-c:a", "aac"];
    let vp9: &[&str] = &["-c:v", "libvpx-vp9", "-c:a", "libopus"];
    for (name, size, codec, expected) in [
        ("wide.mp4", "320x180", h264, (256, 144)),
        ("wide.webm", "320x180", vp9, (256, 144)),
        ("tall.mkv", "180x320", h264, (144, 256)),
    ] {
        let video = dir.path().join(name);
        clip(&video, size, codec);
        let thumb = make(&video, Size::Large, &root).unwrap_or_else(|| panic!("no thumbnail for {name}"));
        assert_eq!(check_thumb(&thumb, &video), expected, "{name}");
    }
}

/// One page, 300x200 pt, "Hello" in Helvetica, which the PDF does not
/// embed: pdftoppm needs the system's fonts for it.
fn pdf() -> Vec<u8> {
    let objects = [
        "<< /Type /Catalog /Pages 2 0 R >>",
        "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 200] /Contents 4 0 R \
         /Resources << /Font << /F1 5 0 R >> >> >>",
        "<< /Length 35 >>\nstream\nBT /F1 48 Tf 20 80 Td (Hello) Tj ET\nendstream",
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>",
    ];
    let mut out = b"%PDF-1.4\n".to_vec();
    let mut offsets = Vec::new();
    for (n, object) in objects.iter().enumerate() {
        offsets.push(out.len());
        out.extend(format!("{} 0 obj\n{object}\nendobj\n", n + 1).bytes());
    }
    let xref = out.len();
    out.extend(format!("xref\n0 {}\n0000000000 65535 f \n", objects.len() + 1).bytes());
    for offset in offsets {
        out.extend(format!("{offset:010} 00000 n \n").bytes());
    }
    let trailer =
        format!("trailer\n<< /Size {} /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n", objects.len() + 1);
    out.extend(trailer.bytes());
    out
}

#[test]
#[ignore = "needs bubblewrap, user namespaces and pdftoppm: the isla-files-sandbox check"]
fn pdf_thumbnail_in_the_sandbox() {
    let dir = tempfile::tempdir().unwrap();
    let root = dir.path().join("thumbnails");
    let doc = dir.path().join("page.pdf");
    std::fs::write(&doc, pdf()).unwrap();
    let thumb = make(&doc, Size::Large, &root).expect("no thumbnail for the PDF");
    assert_eq!(check_thumb(&thumb, &doc), (256, 171));
}
