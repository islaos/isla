# Thumbnails

Thumbnails in the freedesktop cache, shared with other file managers.

Requests wait in one queue for a few low priority workers. Files are untrusted: images, videos and PDFs are decoded only inside `sandbox/`, and this process reads back a small PNG with limits. The sandbox fails closed: when it cannot be set up there is no thumbnail.

<!-- pages:start -->

## Small folders

- `sandbox/`: The sandbox the thumbnail tools (ffmpeg, ffprobe, pdftoppm and the image decoder, this binary's `image-thumb` mode) run in.
- `tests/`: Tests of image, video and PDF thumbnails.

## Files

- `cache.rs`: Thumbnail cache naming (GLib-style `file://` URI, md5 file names) and validation of cached PNGs by their `Thumb::MTime`.
- `generate.rs`: Makes one thumbnail: reuses a valid cached one, honours fail markers, renders the file, then stores the PNG or a fail marker.
- `image_job.rs`: Image thumbnails decoded in the sandbox.
- `mod.rs`: Freedesktop thumbnails ($XDG_CACHE_HOME/thumbnails).
- `queue.rs`: The thumbnail work queue and its low priority worker threads, which emit one `thumb` event per finished (or dropped) request.
- `render.rs`: Picks a thumbnailer by file kind.
- `tests.rs`: Tests for thumbnail naming, generation, validation and fail markers.
- `tools.rs`: Thumbnails through ffmpeg, ffprobe and pdftoppm, each run in the sandbox.
- `write.rs`: Encodes thumbnails as 8-bit PNGs with tEXt chunks and writes them atomically with the spec's permissions (0700 dirs, 0600 files).

<!-- pages:end -->
