//! Freedesktop thumbnails ($XDG_CACHE_HOME/thumbnails). PROTOCOL.md,
//! "Thumbnails".
//!
//! Requests land in one queue drained by a few low priority workers, so a
//! folder of photos never starves the rest of the core. Each thumbnail is
//! written the way the spec asks (PNG with `Thumb::URI` and `Thumb::MTime`,
//! temp file plus rename, 0700 dirs, 0600 files), so Nautilus and Isla
//! share the cache.

use std::collections::{HashSet, VecDeque};
use std::fs::{DirBuilder, OpenOptions};
use std::io::{BufReader, Read, Write};
use std::os::unix::fs::{DirBuilderExt, MetadataExt, OpenOptionsExt};
use std::path::{Path, PathBuf};
use std::process::{Command, Stdio};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Condvar, LazyLock, Mutex, Once};
use std::time::{Duration, Instant};

use anyhow::{Context, Result, anyhow};
use image::{DynamicImage, ImageDecoder, ImageReader, imageops::FilterType};
use md5::{Digest, Md5};
use serde_json::json;

use crate::proto::{Handled, Req};

/// Workers making thumbnails in parallel.
const WORKERS: usize = 3;
/// Images above this are not worth decoding for a thumbnail.
const MAX_IMAGE_BYTES: u64 = 200 * 1024 * 1024;
/// ffmpeg and pdftoppm get this long before they are killed.
const TOOL_TIMEOUT: Duration = Duration::from_secs(15);
/// Cap on what a helper may print, far above any real thumbnail.
const MAX_TOOL_OUTPUT: u64 = 64 * 1024 * 1024;

/// `file://` URI of `path` escaped like GLib's `g_filename_to_uri`, which
/// is what the thumbnail spec hashes: ASCII letters, digits and
/// `!$&'()*+,-./:=@_~` stay, everything else becomes `%XX` (upper case).
pub fn uri_for(path: &Path) -> String {
    use std::os::unix::ffi::OsStrExt;
    let mut uri = String::from("file://");
    for &b in path.as_os_str().as_bytes() {
        let keep = b.is_ascii_alphanumeric() || b"!$&'()*+,-./:=@_~".contains(&b);
        if keep {
            uri.push(b as char);
        } else {
            uri.push_str(&format!("%{b:02X}"));
        }
    }
    uri
}

pub fn cache_root() -> PathBuf {
    std::env::var_os("XDG_CACHE_HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|| crate::entry::home().join(".cache"))
        .join("thumbnails")
}

/// Where the thumbnail of `path` at `size` (`normal`, `large`, `x-large`,
/// `xx-large`) lives, whether or not it exists.
pub fn thumb_path(path: &Path, size: &str) -> PathBuf {
    thumb_path_in(&cache_root(), path, size)
}

fn thumb_path_in(root: &Path, path: &Path, size: &str) -> PathBuf {
    root.join(size).join(format!("{}.png", md5_hex(&uri_for(path))))
}

fn md5_hex(text: &str) -> String {
    Md5::digest(text.as_bytes()).iter().map(|b| format!("{b:02x}")).collect()
}

/// The cached `large` thumbnail of `path` if it is at least as new as the
/// file (`mtime`). Cheap enough for listings: one stat, no PNG read.
pub fn cached(path: &Path, mtime: i64) -> Option<String> {
    let thumb = thumb_path(path, "large");
    let meta = std::fs::metadata(&thumb).ok()?;
    if meta.mtime() >= mtime { thumb.to_str().map(str::to_owned) } else { None }
}

/// The spec's size buckets.
#[derive(Clone, Copy, PartialEq, Eq, Hash, Debug)]
pub enum Size {
    Normal,
    Large,
    XLarge,
    XXLarge,
}

impl Size {
    pub fn parse(name: &str) -> Option<Size> {
        match name {
            "normal" => Some(Size::Normal),
            "large" => Some(Size::Large),
            "x-large" => Some(Size::XLarge),
            "xx-large" => Some(Size::XXLarge),
            _ => None,
        }
    }

    /// Directory name under the cache root.
    pub fn dir(self) -> &'static str {
        match self {
            Size::Normal => "normal",
            Size::Large => "large",
            Size::XLarge => "x-large",
            Size::XXLarge => "xx-large",
        }
    }

    /// Longest side in pixels.
    pub fn px(self) -> u32 {
        match self {
            Size::Normal => 128,
            Size::Large => 256,
            Size::XLarge => 512,
            Size::XXLarge => 1024,
        }
    }
}

pub fn handle(req: Req) -> Handled {
    match req.cmd.as_str() {
        "thumbs" => {
            let paths = match req.strs("paths") {
                Ok(paths) => paths,
                Err(error) => {
                    req.err(error);
                    return Ok(());
                }
            };
            let name = req.str_or("size", "large");
            let Some(size) = Size::parse(&name) else {
                req.err(format!("unknown thumbnail size `{name}`"));
                return Ok(());
            };
            // Reply first: the events for these paths must follow it.
            req.ok(json!({}));
            start_workers();
            QUEUE.push(paths.into_iter().map(PathBuf::from), size);
            Ok(())
        }
        _ => Err(req),
    }
}

/// Pending work. `queued` holds every (path, size) waiting or in progress,
/// so asking again for one of them adds nothing: its event is coming.
struct Queue {
    state: Mutex<State>,
    wake: Condvar,
}

#[derive(Default)]
struct State {
    jobs: VecDeque<(PathBuf, Size)>,
    queued: HashSet<(PathBuf, Size)>,
}

static QUEUE: LazyLock<Queue> =
    LazyLock::new(|| Queue { state: Mutex::new(State::default()), wake: Condvar::new() });

/// The workers start with the first request, not with the core.
fn start_workers() {
    static STARTED: Once = Once::new();
    STARTED.call_once(|| {
        for n in 0..WORKERS {
            let spawned = std::thread::Builder::new().name(format!("thumbs-{n}")).spawn(worker);
            if let Err(error) = spawned {
                eprintln!("isla-files: cannot start a thumbnail worker: {error}");
            }
        }
    });
}

impl Queue {
    fn push(&self, paths: impl Iterator<Item = PathBuf>, size: Size) {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        for path in paths {
            if state.queued.insert((path.clone(), size)) {
                state.jobs.push_back((path, size));
            }
        }
        drop(state);
        self.wake.notify_all();
    }

    fn pop(&self) -> (PathBuf, Size) {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        loop {
            if let Some(job) = state.jobs.pop_front() {
                return job;
            }
            state = self.wake.wait(state).unwrap_or_else(|e| e.into_inner());
        }
    }

    fn done(&self, path: &Path, size: Size) {
        let mut state = self.state.lock().unwrap_or_else(|e| e.into_inner());
        state.queued.remove(&(path.to_path_buf(), size));
    }
}

fn worker() {
    // Thumbnails are background work: lower this thread (Linux nice values
    // are per thread) and with it the ffmpeg and pdftoppm it starts.
    // SAFETY: plain syscalls on the calling thread.
    unsafe {
        libc::setpriority(libc::PRIO_PROCESS, libc::gettid() as libc::id_t, 10);
    }
    let queue = &*QUEUE;
    let root = cache_root();
    loop {
        let (path, size) = queue.pop();
        let thumb = make(&path, size, &root);
        queue.done(&path, size);
        crate::proto::event(
            "thumb",
            json!({
                "path": path.to_string_lossy(),
                "size": size.dir(),
                "thumb": thumb.as_deref().map(Path::to_string_lossy).unwrap_or_default(),
            }),
        );
    }
}

/// Why a thumbnail could not be made.
enum Failure {
    /// Not for this file now (no thumbnailer, a helper is not installed,
    /// too big): no fail marker, a later request may succeed.
    Skip(String),
    /// The file itself is broken: record it in `fail/isla-files`.
    Broken(anyhow::Error),
}

impl From<anyhow::Error> for Failure {
    fn from(error: anyhow::Error) -> Self {
        Failure::Broken(error)
    }
}

/// The thumbnail of `path` at `size` under `root` (the `thumbnails`
/// directory), reusing a valid one or making it. `None` when there is none.
pub fn make(path: &Path, size: Size, root: &Path) -> Option<PathBuf> {
    let meta = std::fs::metadata(path).ok()?;
    if !meta.is_file() {
        return None;
    }
    let mtime = meta.mtime();
    let uri = uri_for(path);
    let hash = md5_hex(&uri);
    let target = root.join(size.dir()).join(format!("{hash}.png"));
    if is_valid(&target, mtime) {
        return Some(target);
    }
    let fail = root.join("fail").join("isla-files").join(format!("{hash}.png"));
    if text_mtime(&fail) == Some(mtime) {
        return None;
    }

    let name = path.file_name()?.to_string_lossy();
    let mime = crate::entry::mime_of(&name, false);
    let mut texts = vec![
        ("Thumb::URI", uri),
        ("Thumb::MTime", mtime.to_string()),
        ("Thumb::Size", meta.len().to_string()),
        ("Thumb::Mimetype", mime.clone()),
        ("Software", "isla-files".to_owned()),
    ];
    let px = size.px();
    let made = match crate::entry::kind_of(&name, &mime, false, false) {
        "image" if meta.len() > MAX_IMAGE_BYTES => Err(Failure::Skip("image too large".into())),
        "image" => from_image(path, px).map(|(image, (w, h))| {
            texts.push(("Thumb::Image::Width", w.to_string()));
            texts.push(("Thumb::Image::Height", h.to_string()));
            image
        }),
        "video" => from_ffmpeg(path, px, true),
        "audio" => from_ffmpeg(path, px, false),
        "pdf" => from_pdf(path, px),
        _ => return None,
    };
    match made {
        Ok(image) => match encode(&image, &texts).and_then(|png| write_atomic(&target, &png)) {
            Ok(()) => Some(target),
            Err(error) => {
                eprintln!("isla-files: cannot write thumbnail of {}: {error:#}", path.display());
                None
            }
        },
        Err(Failure::Skip(why)) => {
            eprintln!("isla-files: no thumbnail for {}: {why}", path.display());
            None
        }
        Err(Failure::Broken(error)) => {
            eprintln!("isla-files: thumbnail of {} failed: {error:#}", path.display());
            let marker = DynamicImage::new_rgba8(1, 1);
            if let Err(error) = encode(&marker, &texts).and_then(|png| write_atomic(&fail, &png)) {
                eprintln!("isla-files: cannot write fail marker: {error:#}");
            }
            None
        }
    }
}

/// A thumbnail stays valid while its `Thumb::MTime` matches the file; a
/// thumbnail without one (some writers skip it) counts if it is newer.
fn is_valid(thumb: &Path, mtime: i64) -> bool {
    let Ok(meta) = std::fs::metadata(thumb) else { return false };
    match text_mtime(thumb) {
        Some(stored) => stored == mtime,
        None => meta.mtime() >= mtime,
    }
}

/// `Thumb::MTime` of a thumbnail PNG. Writers put their tEXt chunks before
/// the image data, so reading the header is enough.
fn text_mtime(png_path: &Path) -> Option<i64> {
    text_of(png_path, "Thumb::MTime")?.trim().parse().ok()
}

fn text_of(png_path: &Path, key: &str) -> Option<String> {
    let file = std::fs::File::open(png_path).ok()?;
    let reader = png::Decoder::new(BufReader::new(file)).read_info().ok()?;
    let info = reader.info();
    info.uncompressed_latin1_text.iter().find(|t| t.keyword == key).map(|t| t.text.clone())
}

/// Decodes an image with the `image` crate (honouring EXIF orientation)
/// and scales it down; formats it cannot read go through ffmpeg. Returns
/// the thumbnail and the original dimensions.
fn from_image(path: &Path, px: u32) -> Result<(DynamicImage, (u32, u32)), Failure> {
    let decoded = (|| -> image::ImageResult<DynamicImage> {
        let mut decoder = ImageReader::open(path)?.with_guessed_format()?.into_decoder()?;
        let orientation = decoder.orientation()?;
        let mut image = DynamicImage::from_decoder(decoder)?;
        image.apply_orientation(orientation);
        Ok(image)
    })();
    let image = match decoded {
        Ok(image) => image,
        // AVIF, HEIF, SVG and friends: ffmpeg knows some of them.
        Err(image::ImageError::Unsupported(_)) => {
            let image = from_ffmpeg(path, px, false)?;
            let dims = (image.width(), image.height());
            return Ok((image, dims));
        }
        Err(error) => return Err(Failure::Broken(error.into())),
    };
    let dims = (image.width(), image.height());
    Ok((fit(image, px), dims))
}

/// Scales `image` to fit in `px` x `px`, keeping its aspect ratio. Small
/// images stay as they are (the spec asks not to upscale).
fn fit(image: DynamicImage, px: u32) -> DynamicImage {
    if image.width() <= px && image.height() <= px {
        return image;
    }
    // Huge photos: a fast box reduction to twice the target first, then a
    // proper filter, which is both quick and sharp.
    let image = if image.width() > px * 4 || image.height() > px * 4 {
        image.thumbnail(px * 2, px * 2)
    } else {
        image
    };
    image.resize(px, px, FilterType::Triangle)
}

/// A frame of a video (at 10% of its length, or 1 s when that is unknown),
/// or the cover art of an audio file, scaled by ffmpeg.
fn from_ffmpeg(path: &Path, px: u32, seek: bool) -> Result<DynamicImage, Failure> {
    let at = if seek { duration(path).map(|d| d * 0.1).unwrap_or(1.0) } else { 0.0 };
    let frame = match ffmpeg_frame(path, px, at)? {
        // Shorter than the guess: take the first frame instead.
        bytes if bytes.is_empty() && at > 0.0 => ffmpeg_frame(path, px, 0.0)?,
        bytes => bytes,
    };
    if frame.is_empty() {
        return Err(Failure::Broken(anyhow!("ffmpeg produced no frame")));
    }
    let image = image::load_from_memory_with_format(&frame, image::ImageFormat::Png)
        .context("ffmpeg output is not a PNG")?;
    Ok(fit(image, px))
}

fn ffmpeg_frame(path: &Path, px: u32, at: f64) -> Result<Vec<u8>, Failure> {
    // `min(iw,px)` keeps small videos from being upscaled.
    let scale = format!("scale=w=min(iw\\,{px}):h=min(ih\\,{px}):force_original_aspect_ratio=decrease");
    let mut cmd = Command::new("ffmpeg");
    cmd.args(["-nostdin", "-v", "error", "-ss", &format!("{at:.3}"), "-i"]).arg(path).args([
        "-an",
        "-sn",
        "-frames:v",
        "1",
        "-vf",
        &scale,
        "-f",
        "image2pipe",
        "-vcodec",
        "png",
        "-",
    ]);
    run_tool(cmd)
}

/// Length in seconds from ffprobe, if it can tell.
fn duration(path: &Path) -> Option<f64> {
    let mut cmd = Command::new("ffprobe");
    cmd.args(["-v", "error", "-show_entries", "format=duration", "-of", "default=nw=1:nk=1"]).arg(path);
    let out = run_tool(cmd).ok()?;
    let seconds: f64 = String::from_utf8_lossy(&out).trim().parse().ok()?;
    (seconds.is_finite() && seconds > 0.0).then_some(seconds)
}

/// The first page of a PDF rendered by pdftoppm, its long side `px`.
fn from_pdf(path: &Path, px: u32) -> Result<DynamicImage, Failure> {
    let mut cmd = Command::new("pdftoppm");
    cmd.args(["-png", "-f", "1", "-l", "1", "-scale-to", &px.to_string(), "-singlefile"]).arg(path);
    let out = run_tool(cmd)?;
    if out.is_empty() {
        return Err(Failure::Broken(anyhow!("pdftoppm produced no page")));
    }
    let image = image::load_from_memory_with_format(&out, image::ImageFormat::Png)
        .context("pdftoppm output is not a PNG")?;
    Ok(fit(image, px))
}

/// Runs a helper and returns its stdout. A helper that is not installed is
/// a `Skip` (installing it later must work); one that fails or runs past
/// `TOOL_TIMEOUT` is `Broken`.
fn run_tool(mut cmd: Command) -> Result<Vec<u8>, Failure> {
    let program = cmd.get_program().to_string_lossy().into_owned();
    cmd.stdin(Stdio::null()).stdout(Stdio::piped()).stderr(Stdio::piped());
    let mut child = match cmd.spawn() {
        Ok(child) => child,
        Err(error) if error.kind() == std::io::ErrorKind::NotFound => {
            return Err(Failure::Skip(format!("{program} is not installed")));
        }
        Err(error) => return Err(Failure::Skip(format!("cannot run {program}: {error}"))),
    };
    // Drain both pipes on their own threads so a chatty helper never
    // blocks on a full pipe while we wait for it.
    let drain = |pipe: Option<Box<dyn Read + Send>>, cap: u64| {
        std::thread::spawn(move || {
            let mut data = Vec::new();
            if let Some(pipe) = pipe {
                let _ = pipe.take(cap).read_to_end(&mut data);
            }
            data
        })
    };
    let stdout = drain(child.stdout.take().map(|p| Box::new(p) as Box<dyn Read + Send>), MAX_TOOL_OUTPUT);
    let stderr = drain(child.stderr.take().map(|p| Box::new(p) as Box<dyn Read + Send>), 64 * 1024);
    let start = Instant::now();
    let status = loop {
        match child.try_wait() {
            Ok(Some(status)) => break status,
            Ok(None) if start.elapsed() > TOOL_TIMEOUT => {
                let _ = child.kill();
                let _ = child.wait();
                return Err(Failure::Broken(anyhow!("{program} timed out")));
            }
            Ok(None) => std::thread::sleep(Duration::from_millis(20)),
            Err(error) => return Err(Failure::Broken(anyhow!("waiting for {program}: {error}"))),
        }
    };
    let out = stdout.join().unwrap_or_default();
    let err = stderr.join().unwrap_or_default();
    if !status.success() {
        let err = String::from_utf8_lossy(&err);
        let first = err.lines().next().unwrap_or("").trim();
        return Err(Failure::Broken(anyhow!("{program} failed ({status}): {first}")));
    }
    Ok(out)
}

/// An 8-bit PNG of `image` carrying `texts` as tEXt chunks (before IDAT,
/// where readers look).
fn encode(image: &DynamicImage, texts: &[(&str, String)]) -> Result<Vec<u8>> {
    let (color, data) = if image.color().has_alpha() {
        (png::ColorType::Rgba, image.to_rgba8().into_raw())
    } else {
        (png::ColorType::Rgb, image.to_rgb8().into_raw())
    };
    let mut out = Vec::new();
    let mut encoder = png::Encoder::new(&mut out, image.width(), image.height());
    encoder.set_color(color);
    encoder.set_depth(png::BitDepth::Eight);
    for (key, value) in texts {
        encoder.add_text_chunk((*key).to_owned(), value.clone())?;
    }
    let mut writer = encoder.write_header()?;
    writer.write_image_data(&data)?;
    writer.finish()?;
    Ok(out)
}

/// Writes `bytes` to `target` through a temp file in the same directory,
/// so readers (also other programs) never see half a PNG.
fn write_atomic(target: &Path, bytes: &[u8]) -> Result<()> {
    static SERIAL: AtomicU64 = AtomicU64::new(0);
    let dir = target.parent().ok_or_else(|| anyhow!("thumbnail path has no directory"))?;
    DirBuilder::new()
        .recursive(true)
        .mode(0o700)
        .create(dir)
        .with_context(|| format!("creating {}", dir.display()))?;
    let name = target.file_name().unwrap_or_default().to_string_lossy();
    let serial = SERIAL.fetch_add(1, Ordering::Relaxed);
    let tmp = dir.join(format!(".{name}.isla-{}-{serial}.tmp", std::process::id()));
    let written = (|| -> std::io::Result<()> {
        let mut file = OpenOptions::new().write(true).create_new(true).mode(0o600).open(&tmp)?;
        file.write_all(bytes)?;
        std::fs::rename(&tmp, target)
    })();
    if written.is_err() {
        let _ = std::fs::remove_file(&tmp);
    }
    written.with_context(|| format!("writing {}", target.display()))
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::os::unix::fs::PermissionsExt;

    #[test]
    fn uri_escaping_matches_glib() {
        assert_eq!(uri_for(Path::new("/home/u/a b#c%.png")), "file:///home/u/a%20b%23c%25.png");
        assert_eq!(uri_for(Path::new("/tmp/(x)+y=z@~.jpg")), "file:///tmp/(x)+y=z@~.jpg");
        assert_eq!(uri_for(Path::new("/tmp/ç.jpg")), "file:///tmp/%C3%A7.jpg");
    }

    #[test]
    fn thumb_name_is_md5_of_uri() {
        // md5("file:///home/jens/photos/me.png"), the spec's own example.
        let path = thumb_path(Path::new("/home/jens/photos/me.png"), "normal");
        assert!(path.ends_with("normal/c6ee772d9e49320e97ec29a7eb5b1697.png"), "{path:?}");
    }

    fn gradient(w: u32, h: u32) -> image::RgbImage {
        image::RgbImage::from_fn(w, h, |x, y| image::Rgb([(x % 256) as u8, (y % 256) as u8, 128]))
    }

    /// Checks a written thumbnail against the spec and returns its size.
    fn check_thumb(thumb: &Path, source: &Path) -> (u32, u32) {
        let meta = std::fs::metadata(source).unwrap();
        assert_eq!(text_of(thumb, "Thumb::URI").unwrap(), uri_for(source));
        assert_eq!(text_mtime(thumb), Some(meta.mtime()));
        assert_eq!(text_of(thumb, "Thumb::Size").unwrap(), meta.len().to_string());
        assert_eq!(text_of(thumb, "Software").unwrap(), "isla-files");
        let mode = std::fs::metadata(thumb).unwrap().permissions().mode() & 0o777;
        assert_eq!(mode, 0o600);
        let dir_mode = std::fs::metadata(thumb.parent().unwrap()).unwrap().permissions().mode() & 0o777;
        assert_eq!(dir_mode, 0o700);
        let image = image::open(thumb).unwrap();
        (image.width(), image.height())
    }

    #[test]
    fn png_and_jpeg_thumbnails() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path().join("thumbnails");
        let png = dir.path().join("wide image.png");
        gradient(1000, 500).save(&png).unwrap();
        let jpeg = dir.path().join("tall.jpg");
        gradient(300, 900).save(&jpeg).unwrap();

        let thumb = make(&png, Size::Large, &root).unwrap();
        assert_eq!(thumb, thumb_path_in(&root, &png, "large"));
        assert_eq!(check_thumb(&thumb, &png), (256, 128));

        let thumb = make(&jpeg, Size::Large, &root).unwrap();
        let (w, h) = check_thumb(&thumb, &jpeg);
        assert_eq!(h, 256);
        assert!((84..=86).contains(&w), "{w}");
        assert_eq!(text_of(&thumb, "Thumb::Image::Height").unwrap(), "900");

        // Valid now: asking again reuses the file untouched.
        let before = std::fs::metadata(&thumb).unwrap().modified().unwrap();
        assert_eq!(make(&jpeg, Size::Large, &root).unwrap(), thumb);
        assert_eq!(std::fs::metadata(&thumb).unwrap().modified().unwrap(), before);
    }

    #[test]
    fn small_images_are_not_upscaled() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path().join("thumbnails");
        let png = dir.path().join("icon.png");
        gradient(40, 30).save(&png).unwrap();
        let thumb = make(&png, Size::XLarge, &root).unwrap();
        assert!(thumb.starts_with(root.join("x-large")));
        assert_eq!(check_thumb(&thumb, &png), (40, 30));
    }

    #[test]
    fn stale_thumbnail_is_remade() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path().join("thumbnails");
        let png = dir.path().join("a.png");
        gradient(300, 300).save(&png).unwrap();
        let thumb = make(&png, Size::Large, &root).unwrap();
        // Pretend the source changed: a different stored mtime.
        let image = image::open(&thumb).unwrap();
        let texts = [("Thumb::URI", uri_for(&png)), ("Thumb::MTime", "1".to_owned())];
        std::fs::write(&thumb, encode(&image, &texts).unwrap()).unwrap();
        assert!(!is_valid(&thumb, std::fs::metadata(&png).unwrap().mtime()));
        make(&png, Size::Large, &root).unwrap();
        check_thumb(&thumb, &png);
    }

    #[test]
    fn corrupt_image_gets_a_fail_marker() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path().join("thumbnails");
        let bad = dir.path().join("broken.png");
        std::fs::write(&bad, b"\x89PNG\r\n\x1a\nnot really a png").unwrap();
        assert_eq!(make(&bad, Size::Large, &root), None);
        let marker = root.join("fail/isla-files").join(format!("{}.png", md5_hex(&uri_for(&bad))));
        check_thumb(&marker, &bad);
        assert!(!thumb_path_in(&root, &bad, "large").exists());
        // The marker short-circuits the next attempt.
        assert_eq!(make(&bad, Size::Large, &root), None);
    }

    #[test]
    fn no_thumbnailer_no_marker() {
        let dir = tempfile::tempdir().unwrap();
        let root = dir.path().join("thumbnails");
        let text = dir.path().join("notes.txt");
        std::fs::write(&text, "hi").unwrap();
        assert_eq!(make(&text, Size::Large, &root), None);
        assert!(!root.exists());
    }
}
