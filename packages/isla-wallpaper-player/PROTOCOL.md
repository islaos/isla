# isla-wallpaper-player protocol

Fixed-size binary packets over an `AF_UNIX` `SOCK_SEQPACKET` socket, one
packet per datagram, fds by `SCM_RIGHTS`. Isla (`Isla.Wallpaper`'s
`VideoWallpaper`, `packages/isla-native/wallpaper/src/video/`, and
`Isla.Viewer`'s `ViewImage` and `ViewVideo`) starts one player per video or
picture it shows, in the sandbox below, with the socket on fd 3.
stdin and stdout are `/dev/null`; stderr is a pipe Isla reads and bounds
(20 lines, then it closes it). The player writes a few lines there (what
it probed, the device, the pool, the first frame, errors), at most 12 a
start counting mpv's errors (`ISLA_PLAYER_MPV_LOG=1` lifts the cap), never
one per frame. It ignores `SIGPIPE`: once Isla closed the pipe a write
fails, the player goes on.

The packet and its checks are `proto/wallproto.h` and `proto/wallproto.cpp`,
which both ends compile. Every packet is 72 bytes, every field always
present, the fields a kind does not use zero. A packet that fails its
check ends the conversation: the player answers `Error{ErrorInternal}` and
exits, Isla kills the player. On top, `proto/intake.h` / `intake.cpp` are
Isla's rules for what the player may send when, per mode (`PlayIntake`,
`SoftIntake`, `ViewIntake`, `ExportIntake`, `WatchIntake`, `RateLimit`); the player obeys
them, and a player that breaks them is killed:

- Play: `Ready` once, before the one dmabuf `Buffers` of `kPool`; a memfd
  `Buffers` only once, after Isla's `Fallback`, of `kPool` slots with a
  stride of `width * 4`; every dmabuf `Frame` carries its sync_file, a memfd
  `Frame` none.
- Preview and Still: `Ready` once, then one memfd `Buffers` (Still: 1 slot;
  Preview: 1 to 60) with rows of `width * 4` rounded up to 64 bytes, then
  unfenced `Frame`s.
- View: `Ready` once (with `kReadyImage`), then exactly one memfd `Buffers`
  of 1 slot fitted inside Open's box and within `kMaxViewPixels`, rows of
  `width * 4` rounded up to 64 bytes, then exactly one unfenced `Frame{0}`;
  anything else is malformed.
- Export: `Ready` once (with `kReadyImage`), then exactly one memfd
  `Buffers` of 1 slot at `Ready`'s own size, `AB24`, rows of `width * 4`
  rounded up to 64 bytes, then exactly one unfenced `Frame{0}`; anything
  else is malformed.
- Watch: Play's rules, but the buffers' size fits inside Open's box (the
  memfd's equals the dmabufs'); `Position` only after `Ready`, at most 8 in
  any sliding second (state changes included), its time at most a second
  past `Ready`'s duration when that is known.
- At most `2 * fps + 4` frames in any one second window (fps from `Ready`,
  30 when 0; at most 30 for Preview and Still).

```
Isla -> player   Open{mode, decoder, width, height, flags, device, timeUs} + video fd [+ pipe write end]
                 Play | Release{index} [+ sync_file] | Fallback | Quit
                 Control{code, index, timeUs}
player -> Isla   Ready{width, height, code, decoder, fpsMilli, timeUs, flags}
                 Buffers{mode, width, height, stride, offset, fourcc, modifier, index} + fds
                 Frame{index, timeUs} [+ sync_file]
                 Position{code, timeUs}
                 Error{code, width, height, fpsMilli, timeUs}
```

## Open

The first packet, and only once; anything else first, or a second `Open`,
is `ErrorInternal`. Its fd is the video or picture, opened by Isla read
only (a regular file: the sandbox has no path to it). `width` and `height`
are the size the player renders at: the output's pixels for Play, 320x180
for Preview, 400x225 for Still; Play, Preview and Still keep the picture's
aspect and crop it to fill that size. Export has none (both 0): the
picture keeps its own size. For View and Watch they are a box:
the picture keeps its aspect and fits inside it, never cropped and never
upscaled (View's box may be up to `kMaxImageSide` a side; Play's and
Watch's up to 7680x4320). `timeUs` is where to start. `decoder` is Auto,
Gpu or Cpu (Decoders below; View and Export: Cpu only); `device` is the render
node's minor (`/dev/dri/renderD<device>`) in Play and Watch mode, 0
otherwise. `flags`: `kFlagCap30` (at most about 30 frames a second; not in
View), `kFlagPreroll` (Play and Watch: the first frame, then wait for
`Play`), `kFlagAudio` (Watch: `Open` carries a 2nd fd, the write end of a
pipe for the sound) and `kFlagLoop` (Watch: start looping). View and
Export take no flags. The player takes the 2nd fd only when it is a FIFO (a pipe) opened
write only; anything else is `ErrorInternal`.

## Play: the live wallpaper

```
Isla    Open{ModePlay, ...} + fd
player  Ready{...}
player  Buffers{TransportDmabuf, count 3, output size, stride, offset, AB24, modifier} + 3 dmabufs
player  Frame{i, timeUs} + sync_file     (every frame; the fence signals when the render is done)
Isla    Release{i} [+ sync_file]         (Isla's reads of buffer i are done when it signals)
...     loops forever, until Quit or the socket closes
```

- The player renders on the EGL device whose `EGL_DRM_RENDER_NODE_FILE_EXT`
  is `/dev/dri/renderD<device>` (the GPU Isla's Qt renders on), in a
  surfaceless OpenGL core context, into three `GL_RGBA8` textures exported
  with `eglExportDMABUFImageMESA`: one plane, fourcc `AB24` (R, G, B, A
  bytes), the driver's modifier (NVIDIA block linear `0x0300000000e08014`,
  Intel X tiled `0x0100000000000001` on the desk), the same layout for all
  three. Row 0 of a buffer is the top of the picture.
- `Frame{i}`: Isla holds buffer `i` until it sends `Release{i}`. The player
  never renders into a held buffer; with all three held it consumes mpv's
  frame without drawing it. Before reusing buffer `i` it makes its GPU queue
  wait on the release fence (`eglWaitSyncKHR`; a fence it cannot import is
  waited for on the processor, at most 1 s). `Release` of a buffer Isla does
  not hold is `ErrorInternal`.
- `Ready` comes with the first frame, so `decoder` says what really runs:
  `DecoderGpu` only when mpv's `hwdec-current` is `nvdec`. When the Gpu
  decoder was asked for and NVDEC refuses the stream (H.264 4:4:4 or 10-bit,
  for example), mpv would decode in software with the CUDA interop loaded,
  a CUDA context holding the NVIDIA card in P2 (+12 W). So before `Ready`
  the player starts mpv again without the interop (no CUDA context) and
  `Ready` says `DecoderCpu`; it costs about 250 ms more to the first frame.
- A render fence that cannot be made is `ErrorGpuUnavailable`: no dmabuf
  frame goes out without its sync_file.
- With `kFlagPreroll` the player renders and sends the first frame, then
  nothing until `Play` (which may also come earlier: it then plays as soon
  as that frame is out). `Play` without the flag, or twice, is
  `ErrorInternal`.
- **Fallback.** When Isla cannot import the dmabufs it sends `Fallback`
  (once, after `Buffers`). The player answers `Buffers{TransportMemfd,
  count 3, output size, stride width * 4, offset 0, AB24, modifier 0}` with
  one sealed memfd of three slots, and from then on writes slot `i`
  (`glReadPixels`) before `Frame{i}`, which carries no fence. Every hold
  ends at `Fallback`: Isla releases nothing sent before the memfd's
  `Buffers`, ignores the `Frame`s that arrive before it, and from then on
  releases slot `i` once it has copied it (with no fence; one is accepted
  and closed). Right after the memfd's `Buffers` the player draws the
  current picture into slot 0 and sends `Frame{0}` (mpv redraws its last
  frame while paused), so a paused preroll still ends in a frame Isla can
  show, and Isla's `Play` follows it.
- `Quit` or the socket closing: the player exits at once with status 0.
  The buffer on screen stays valid after the exit (pause in Isla is "Quit
  and keep the last buffer").

## Preview: hover in the picker

```
Isla    Open{ModePreview, 320x180, ...} + fd
player  Ready{..., DecoderCpu}
player  Buffers{TransportMemfd, count n, 320x180, stride, offset 0, XB24, 0} + memfd
player  Frame{0, 0}, Frame{1, t1}, ...   (as each frame lands, the first 2 s)
player  Frame{0, 0}, Frame{1, t1}, ...   (then the stored slots again, at the same pace, forever)
```

The first 2 s, decoded on the processor and drawn by libmpv's software
renderer, never faster than about 30 frames a second (frames above that are
skipped). `n` is 2 s at the video's rate capped at 30, at most `kMaxSlots`
(60), and 60 when the rate is unknown; a clip shorter than 2 s fills fewer
slots. Once the 2 s are in, mpv is torn down (no decoder left) and the
player replays `Frame{i, timeUs}` for the stored slots at their recorded
pace, in a loop. Isla never sends `Release` in this mode (it is
`ErrorInternal`). No GPU at all.

## Still: picker thumbnails

```
Isla    Open{ModeStill, 400x225, ...} + fd
player  Ready{..., DecoderCpu}
player  Buffers{TransportMemfd, count 1, 400x225, stride, offset 0, XB24, 0} + memfd
player  Frame{0}
        the player exits 0
```

The first frame (at `Open.timeUs`), drawn by the software renderer. Isla
reads it and closes the socket.

## View: a picture in the viewer

```
Isla    Open{ModeView, DecoderCpu, box width, box height, device 0, flags 0} + picture fd
player  Ready{the upright source's width, height, code, DecoderCpu, fpsMilli, timeUs, kReadyImage [| kReadyAnimated]}
player  Buffers{TransportMemfd, count 1, w, h, stride, offset 0, XB24, 0} + memfd
player  Frame{0, 0}
        the player exits 0
```

One picture, decoded once on the processor (no GPU, no device, as Still)
and drawn by the software renderer. `w x h` is the picture fitted inside
the box and within `kMaxViewPixels` (7680x4320's pixels in any shape):
aspect kept, never cropped (`panscan=0`, the buffer sized to the fit) and
never upscaled. The box may be up to `kMaxImageSide` (16384) a side.

- Formats: PNG (`png_pipe`), JPEG (`jpeg_pipe`), WebP (`webp_pipe`; animated:
  `webp_anim`), GIF (`gif`) and AVIF (`mov`, the AV1 still), FFmpeg 9's
  demuxer names; decoders `png`, `mjpeg`, `webp`, `webp_anim`, `gif`, `av1`
  and `libdav1d` (mpv's codec names `png`, `mjpeg`, `webp`, `webp_anim`,
  `gif`, `av1`; `Ready.code` `CodecPng`, `CodecJpeg`, `CodecWebp`,
  `CodecGif`, and `CodecAv1` for AVIF). Never `image2` (a file pattern) and
  no protocol but `fd`.
- Sizes before any decoding: first the player reads the size the file's
  own header names (PNG's IHDR, GIF's screen, WebP's VP8, VP8L or VP8X
  header, JPEG's frame header after walking its segments; `src/media/header.cpp`,
  bounded `pread`s), then mpv probes the file with libavformat's stream
  probing off (`demuxer-lavf-probe-info=nostreams`: it would decode the
  picture once more, before the checks). Either side above
  `kMaxImageSide` or more than `kMaxImagePixels` (64 million) pixels is
  `ErrorTooLarge`, with the size in `Error`: a 100000x100000 header and a
  20000x20000 PNG of zeros (a 390 KB decompression bomb) are refused in
  under 30 ms, untouched by FFmpeg. That holds for honest headers. The
  header reader also refuses (`ErrorTooLarge`) the headers FFmpeg may read
  another size from: a JPEG frame header other than the first SOF0 to SOF3
  before the scan (FFmpeg skips SOF5 to SOF15 and looks inside JPG and
  JPGn segments, SOF48 included), and an extended WebP (VP8X) whose image
  chunks (a still's VP8 or VP8L, an animation frame's) name a size above
  the caps whatever its canvas says.
- For every other way a decoded size can differ from the header's (AVIF's
  `ispe` against its AV1 sequence header, a frame header hidden where the
  walk does not look, a later image in the same file), the decoder holds
  its own cap: `vd-lavc-o` sets libavcodec's `max_pixels` to
  `kMaxImagePixels` (libdav1d gets it as its `frame_size_limit`), so no
  frame above it is allocated, and the decoded size
  (`video-dec-params/w`, `h`) above the caps is `ErrorTooLarge` too.
- A damaged or truncated picture is `ErrorDecodeFailed`: decoders run with
  `err_detect=explode`, so a cut JPEG fails instead of showing grey (and a
  frame the decoder's cap stopped is one too).
- Orientation: the software renderer ignores mpv's rotation, so mpv runs
  with `video-rotate=no` and the player turns the picture itself: the
  frame's rotation (EXIF orientation, FFmpeg's display matrix on the
  decoded frame), else the container's (AVIF's `irot`), read once the frame
  is decoded (`video-dec-params/rotate`, the one synchronous mpv call, safe
  with direct rendering off). The picture is drawn as stored at the
  rotated fit, then turned 90, 180 or 270 degrees into the slot. `Ready`
  carries the upright size. Mirrored orientations (EXIF 2, 4, 5, 7) are
  turned but not mirrored: mpv does not expose the flip.
- Transparency: a picture with alpha (`video-dec-params/alpha` not `none`)
  is drawn as R, G, B, A and laid over a checkerboard of 16 pixel squares
  in two neutral greys (204 and 153) by the player, straight or
  premultiplied; the slot is then `XB24` like any other.
- Animated GIF and WebP: the first frame only, with `kReadyAnimated`, the
  rate and duration the container gives (0 when unknown); Isla then plays
  the picture with a muted looping Watch.
- Start: 35 to 40 ms from the player's start to its `Frame` for a
  2560x1440 PNG, 60 to 70 ms from `Open` to `Frame` on Isla's side
  (headless client, outside the sandbox, on the desk).

## Export: a picture at its own size

```
Isla    Open{ModeExport, DecoderCpu, 0, 0, device 0, flags 0} + picture fd
player  Ready{the upright source's width, height, code, DecoderCpu, fpsMilli, timeUs, kReadyImage [| kReadyAnimated]}
player  Buffers{TransportMemfd, count 1, width, height, stride, offset 0, AB24, 0} + memfd
player  Frame{0, 0}
        the player exits 0
```

The viewer's Edit and Copy: View's decoding (its formats, header and
decoder caps, orientation, first frame of an animation, sandbox and
decoders) with the picture kept as it is. The buffer is the upright
source at its own size, never scaled: a source above `kMaxImageSide` a
side or `kMaxImagePixels` in all is `ErrorTooLarge`, never shrunk. Its
rows are R, G, B, A with straight alpha (`AB24`): no checkerboard; an
opaque picture's alpha is 255, a premultiplied one's colours are divided
back. A one-slot `AB24` memfd may hold up to `kMaxImagePixels` (View's
`XB24` one stays within `kMaxViewPixels`), sealed against writes as
View's. Isla's `ImageExport` (Isla.Viewer) encodes it to PNG off the GUI
thread. On the desk, outside the sandbox: a 7000x6000 (42 MP) JPEG
exports at 7000x6000 and a 9000x8000 (72 MP) one is refused as too large
(`tools/headless`, below).

## Watch: a video in the viewer

```
Isla    Open{ModeWatch, decoder, box width, box height, device, kFlagPreroll [| kFlagAudio] [| kFlagLoop], timeUs} + video fd [+ pipe write end]
player  Ready{the upright video's width, height, code, decoder used, fpsMilli, timeUs (duration), [kReadyImage | kReadyAnimated] [| kReadyAudio]}
player  Buffers{TransportDmabuf, count 3, w, h, ...} + 3 dmabufs
player  Frame{i, t} + sync_file          (the first frame, then nothing until Play)
player  Position{StatePaused, t}
Isla    Play
player  Frame{i, t} + sync_file ...      (at the video's rate; Release as Play)
player  Position{StatePlaying, t} ...    (every 250 ms at most while playing)
Isla    Control{code, index, timeUs}     (any time after Ready)
player  Position{code, t}                (each state change and landed seek)
Isla    Quit
```

Play mode's pool, fences, `Release`, `Fallback` and memfd, preroll and
NVDEC rules, with these differences:

- The buffers are the video fitted inside the box: aspect kept, never
  cropped (`panscan=0`), never upscaled. A rotated video (the container's
  rotation) fits by its upright size, and `Ready` carries that size.
- Containers and codecs: Play's (`mov`, `matroska`; h264, hevc, vp8, vp9,
  av1) plus GIF (`gif`) and animated WebP (`webp_anim`) for animated
  pictures (`Ready.flags` `kReadyImage | kReadyAnimated`). Limits as Play
  (7680x4320, 240 fps, 6 h). A rate the container does not give (a GIF's)
  is capped at about 30 fps, as `kFlagCap30`.
- `Control`, only after `Ready` (before it, `ErrorInternal`); each reads
  its own field, the other is 0:

  | code | reads | mpv |
  |---|---|---|
  | `ControlPause` (1), `ControlResume` (2) | nothing | `pause` |
  | `ControlSeek` (3) | `timeUs` in [0, 6 h] | `seek <t> absolute+exact` |
  | `ControlSpeed` (4) | `index`: 250 to 2000 permille | `speed`; the pitch is kept (`scaletempo2`) |
  | `ControlLoop` (5) | `index`: 0 or 1 | `loop-file` |
  | `ControlAudioDelay` (6) | `timeUs` in [-2 s, +2 s] | `audio-delay` |

- `Position{code, timeUs}`: `StatePaused`, `StatePlaying`, `StateEnded` on
  each change (the first right after `Ready`), `StateSeeked` when a seek
  landed (mpv's playback restart; the state follows it), and the time
  every 250 ms at most while playing. At most 6 in any second (state
  changes first, the clock waits; `WatchIntake` allows 8), the time at
  most the duration.
- The end without loop: `keep-open=yes` holds the last frame (paused,
  `eof-reached`), `Position{StateEnded}`, and the player waits; a `Seek`
  then `Resume` plays again. With loop, `loop-file=inf`.
- An animated WebP cannot loop by seeking (`webp_anim` cannot seek, and its
  decoder outputs nothing after a flush): the player reads it through
  `/proc/self/fd/<n>` (a fresh offset at each open) and loops it as a
  playlist of itself (`loop-playlist`), the later loads going on from mpv's
  hook at once. Seeking in one does not work.
- **Sound.** With `kFlagAudio` `Open` carries a 2nd fd, the write end of a
  pipe (checked: a FIFO opened write only). When the file has an audio
  track in AAC, Opus, Vorbis, MP3 or FLAC, the player selects it, sets
  `kReadyAudio`, and mpv's `ao=pcm` writes raw s16le, 48000 Hz, stereo
  (`kPcmRate`, `kPcmChannels`), no WAV header (`ao-pcm-waveheader=no`), to
  `/proc/self/fd/<n>`: reopening a pipe through procfs is allowed by the
  Landlock ruleset (a pipe is beneath no rule; tested with the player's
  own ruleset), so no FIFO under `/tmp` and no relay thread are needed.
  Without the flag or an allowlisted track: no audio track, no
  `kReadyAudio`. mpv's pcm output is untimed: it writes as fast as the
  reader takes (its first 1.4 s at once to a fast reader), so the sound's
  pace is the reader's (Isla's `QAudioSink` through a 16 KiB pipe). Isla
  therefore suspends its sink while paused (or the ~85 ms in the pipe play
  past the paused frame), drops what the pipe holds when a seek lands,
  and sends `ControlAudioDelay` (its sink's latency) before `Play`: mpv
  aligns the sound with the picture at the start and at each seek. 48000
  Hz stereo s16 is 192000 bytes a second: the headless client read
  194000 bytes a second over 6 s of a 1080p h264 + AAC clip.

## Memfds

Every memfd is sealed against shrinking and growing (`F_SEAL_SHRINK |
F_SEAL_GROW | F_SEAL_SEAL`), so Isla's mapping never faults, and holds
`count` slots of `stride * height` bytes, slot `i` at `i * stride * height`.
Isla also requires it on tmpfs (`fstatfs`, `TMPFS_MAGIC`), as
`memfd_create` makes them: a hugetlbfs one (`MFD_HUGETLB`) would fault with
`SIGBUS` once its huge pages ran out. View's and Export's one slot is drawn before it
is sent, so the player unmaps it and seals it against writes too
(`F_SEAL_WRITE`, then `F_SEAL_SEAL`), and Isla requires that seal: what it
maps cannot change under it. Play's and Watch's slots are written after
they are sent and keep the seals above.
Rows are top first, `stride` bytes apart, 4 bytes a pixel: R, G, B, A
(`AB24`, Play's fallback, read back from the GL framebuffer mpv rendered
with `flip_y` 0) or R, G, B and a padding byte to ignore (`XB24`, the
software renderer's `rgb0`). The software renderer's stride is the row
rounded up to 64 bytes.

## Limits and errors

After the probe and before any frame, the player refuses a video track
above 7680x4320, above 240 frames a second or longer than 6 h
(`ErrorTooLarge`), a codec off the allowlist (`ErrorUnsupported`), and a
file with no video track (cover art does not count) or a container the
demuxer whitelist refuses (`ErrorNotVideo`). The decoders of every mode
also run with libavcodec's `max_pixels` (Play, Preview, Still and Watch:
7680 * 4320; View and Export: `kMaxImagePixels`), so a frame larger than its
container said is never allocated (it fails as `ErrorDecodeFailed`).

| Code | When |
|---|---|
| `ErrorNotVideo` (1) | no video track, or not ISO-BMFF (mp4, mov) or Matroska (mkv, webm); View: not a PNG, JPEG, WebP, GIF or AVIF; Watch: also GIF and animated WebP |
| `ErrorTooLarge` (2) | above 7680x4320, 240 fps or 6 h; View and Export: a side above 16384 or more than 64 million pixels, from the header, the probe or the decoded frame, or a header FFmpeg may read another size from |
| `ErrorUnsupported` (3) | codec other than h264, hevc, vp8, vp9, av1 (View: png, mjpeg, webp, webp_anim, gif, av1; Watch: the video ones plus gif and webp_anim) |
| `ErrorDecodeFailed` (4) | mpv ended the file in error, or no frame came out (View: a damaged or truncated picture; any mode: a frame above the decoder's `max_pixels`) |
| `ErrorGpuUnavailable` (5) | Play and Watch: no EGL device for the render node, no context, no dmabuf export or fences |
| `ErrorInternal` (6) | a malformed or out of order packet from Isla, or anything else |
| `ErrorKernel` (7) | sent first thing, before Open, by a kernel without Landlock or with its ABI below 3 (Linux 6.2, the truncate right); the player exits 1 |

Every `Error` after the probe carries what it found in `width`, `height`,
`fpsMilli` and `timeUs` (the duration), 0 where unknown, so Isla can say
which limit was crossed. The player exits 1 after `Error`.

## Decoders

`Open.decoder`, in Play and Watch mode (Preview, Still, View and Export always use
the processor):

- **Gpu**: `hwdec=nvdec` through mpv's CUDA interop (zero copy). Only on a
  device running NVIDIA's GL; on any other (Mesa) it decodes on the
  processor. Without NVDEC, mpv falls back to software by itself.
- **Cpu**: `hwdec=no` and `gpu-hwdec-interop=no` (without the second, mpv
  opens a CUDA context anyway and holds the NVIDIA card in P2, +12 W).
- **Auto**: the processor when the codec is h264, vp9 or vp8 and
  `width * height * fps <= kAutoCpuPixelRate`, the graphics card above
  (`chooseDecoder` in `src/core/policy.cpp`, the constant and the codec
  list in one place). `kAutoCpuPixelRate` is 0 for now, so Auto is always
  the graphics card until the RAPL numbers (`tools/wallpaper/rapl-decode.sh`)
  set it.

The rule needs the probe before the render context (mpv fixes its interop
when that is created). The player loads the file with mpv's `on_preloaded`
hook registered: mpv opens the file, reads its tracks and stops before it
selects any or creates a decoder. The player reads the video track there,
checks it, picks the decoder, creates the render context, selects the track
and lets mpv go on. Every mode probes the same way, so the probe costs
nothing extra for Auto (3 to 5 ms from `loadfile` to the hook for a 1440p
mp4 on the desk).

## Cap30

With `kFlagCap30`, a frame due less than 29 ms after the last frame shown
(mpv's display times) is consumed with `MPV_RENDER_PARAM_SKIP_RENDERING`:
mpv's video output still sees it taken, so it never waits 200 ms for it.
60 fps content becomes an even 30; 30 fps or less is untouched.

## mpv

`config=no`, `load-scripts=no`, the built-in scripts off (`osc`, `ytdl`,
stats, console, auto profiles, select, positioning, commands, context
menu), `aid=no` (Watch's sound selects its track at the probe), `sid=no`,
`osd-level=0`, no font provider (no libass or fontconfig), no external
files, `vo=libmpv`, `keepaspect=yes` with `panscan=1.0` (crop to fill;
View and Watch `0.0`, fit inside), `video-latency-hacks=yes` (no 242 ms
stall at each loop wrap), `vd-lavc-threads=4`, `loop-file=inf` in Play,
no `start` when it is 0 (mpv would seek there first). libavformat gets
`protocol_whitelist=fd` and per mode a `format_whitelist` (a whitelist
entry matches any of a demuxer's names: `mov,mp4,m4a,3gp,3g2,mj2` and
`matroska,webm`) and a `codec_whitelist` of the allowlisted decoders for
its stream probing (`src/media/options.cpp`):

| Mode | formats | codecs |
|---|---|---|
| Play, Preview, Still | `mov,matroska` | `h264,hevc,vp8,vp9,libvpx,libvpx-vp9,av1,libdav1d` |
| View, Export | `png_pipe,jpeg_pipe,webp_pipe,webp_anim,gif,mov` | `png,mjpeg,webp,webp_anim,gif,av1,libdav1d` |
| Watch | `mov,matroska,gif,webp_anim` | Play's, `gif,webp_anim`, and with sound `aac,opus,libopus,vorbis,libvorbis,mp3float,mp3,flac` |

View and Export add `video-rotate=no`, `vd-lavc-o=err_detect=explode,max_pixels=64000000`
(the other modes `vd-lavc-o=max_pixels=33177600`),
`demuxer-lavf-probe-info=nostreams` and `image-display-duration=inf`, and
scales with zimg's Lanczos (Preview and Still: bilinear). Watch adds
`keep-open=yes`, and with sound `ao=pcm`, `ao-pcm-waveheader=no`,
`audio-format=s16`, `audio-samplerate=48000`, `audio-channels=stereo`,
`audio-pitch-correction=yes` and `ao-pcm-file=/proc/self/fd/<n>`. mpv reads
the video from the fd `Open` carried (`fd://N`; an animated WebP in Watch
`/proc/self/fd/N`). `ISLA_PLAYER_MPV_LOG=1` in the environment turns on
mpv's verbose log (debugging only); otherwise only mpv's errors reach
stderr.

### The start hang

The phase 0 spike's helper sometimes delivered no frame and sat at 0% CPU
after "No hardware decoding requested", with software decoding. A
backtrace of the hung helper showed a three-way deadlock:

1. the helper's render thread (its only thread) in `mpv_get_property`
   (`playback-time`), waiting for mpv's core lock;
2. the core thread in `avcodec_send_packet`, waiting for an FFmpeg frame
   thread;
3. that frame thread in `get_buffer2_direct` (mpv's direct rendering),
   allocating its picture through `dr_helper_get_image`, which runs on the
   render thread: `mp_dispatch_run` waits for the render thread to process
   its queue, which it never does again.

Direct rendering is on only with `MPV_RENDER_PARAM_ADVANCED_CONTROL`, which
the spike set; then libmpv's render API forbids any synchronous libmpv
call from the render thread ("you must absolutely guarantee it, or a real
deadlock will freeze the mpv core thread forever"). NVDEC frames never take
that path, which is why only software decoding hung, and only when the
property call met a new picture allocation (at start, while the pool fills).

The player never sets `ADVANCED_CONTROL` (and sets `vd-lavc-dr=no` as well),
so the decoder never waits on the player's thread; and once the render
context exists the player calls mpv only asynchronously (`mpv_wait_event`,
observed properties, `mpv_command_async`), but for View's one read of the
decoded picture's parameters after its only frame landed and the hook's
`mpv_hook_continue` of Watch's reopened loop (both safe with direct
rendering off). 50 software-decode starts in a row, plain and in the
sandbox, all delivered frames (`tools/soak.sh`).

## The sandbox

Isla runs the player as (`tools/bwrap-player.sh` prints the same for tests):

```
systemd-run --user --scope --quiet --collect -p MemoryMax=1G -p MemorySwapMax=0 -p CPUQuota=200% -p TasksMax=64 --
bwrap --unshare-all --die-with-parent --new-session --cap-drop ALL --clearenv
  --ro-bind /nix/store /nix/store --dev /dev --proc /proc --tmpfs /tmp
  # Play and Watch only:
  --setenv LD_LIBRARY_PATH /run/opengl-driver/lib --ro-bind-try /run/opengl-driver /run/opengl-driver
  --dev-bind /dev/dri/renderD<minor> /dev/dri/renderD<minor>
  # and, when that node is NVIDIA's, its device nodes:
  --dev-bind /dev/nvidia0 /dev/nvidia0 --dev-bind /dev/nvidiactl /dev/nvidiactl --dev-bind /dev/nvidia-uvm /dev/nvidia-uvm
  # or, on any other (Mesa), the node's sysfs entries, read only:
  --ro-bind /sys/dev/char /sys/dev/char --ro-bind <pci> <pci>
  -- isla-wallpaper-player
```

`<pci>` is `readlink -f /sys/dev/char/226:<minor>/device`, the render
node's PCI device directory: Mesa's EGL device enumeration goes through
libdrm, which finds the node's bus and vendor there; without it the player
finds no EGL device (`ErrorGpuUnavailable`). NVIDIA's EGL finds its device
without `/sys` (tested in this sandbox on the desk, NVDEC included). NVDEC
and NVIDIA's GL need neither `/dev/nvidia-modeset` nor
`/dev/nvidia-uvm-tools`; without `/dev/nvidia-uvm` CUDA does not start
(`cuInit` fails) and the Gpu decoder decodes on the processor. No
`$HOME`, `/run/user`, Wayland, network or D-Bus, and no other path. Preview,
Still, View and Export need no device, no `/sys` and no `/run/opengl-driver`.
Watch runs in Play's sandbox; the one thing it adds is the inherited pipe
fd for its sound (`kFlagAudio`), passed in `Open`, not a path.

First thing in `main`, before reading any packet, the player applies a
Landlock ruleset (`src/sys/landlock.cpp`), then its seccomp filter.

Landlock handles every write-like file access (writing, truncating,
creating, removing, renaming across directories) and allows them only
beneath `/tmp` (the sandbox's tmpfs), plus opening device nodes beneath
`/dev` for writing (the GPU's). Reads are not restricted. So the video fd,
opened read only by Isla, cannot be reopened writable through
`/proc/self/fd/<n>` (that resolves to the file's path, outside both), and
nothing outside `/tmp` is written. A pipe is not a path beneath any rule,
so Watch's sound pipe reopens writable through `/proc/self/fd/<n>` (what
mpv's `ao=pcm` does). On ABI 6 and later it also scopes
abstract unix sockets and signals to the player. It fails closed: a
kernel without Landlock (`ENOSYS`, `EOPNOTSUPP`) or with an ABI below 3
(no truncate right: `open("/proc/self/fd/N", O_RDONLY|O_TRUNC)` would
still truncate the video) gets `Error{ErrorKernel}` and an exit, so Isla
says the video needs Landlock and keeps the still; a kernel that
refuses a ruleset it supports makes the player exit 1.

The seccomp filter (libseccomp, `SCMP_FLTATR_CTL_TSYNC`; `/proc/<pid>/status`
shows `Seccomp: 2`, `NoNewPrivs: 1`) allows everything except, with
`EPERM`: `ptrace`, `process_vm_readv`/`writev`, `bpf`, `perf_event_open`,
`userfaultfd`, `io_uring_*`, `keyctl`, `add_key`, `request_key`, `mount`,
`umount2`, `pivot_root`, the new mount API (`fsopen`, `fsconfig`,
`fsmount`, `move_mount`, `open_tree`, `open_tree_attr`, `mount_setattr`),
`setns`, `unshare`, `kexec_load`, `kexec_file_load`, `init_module`,
`finit_module`, `delete_module`, `execve`, `execveat`, `fork`, `vfork`,
what kernel exploits spray or probe with (`msgget`, `msgsnd`, `msgrcv`,
`msgctl`, `setxattr`, `lsetxattr`, `fsetxattr`, `setxattrat`, `modify_ldt`,
`syslog`, `vmsplice`, `name_to_handle_at`, `open_by_handle_at`), the System V
shared memory calls (`shmget`, `shmat`, `shmctl`: no scope caps them), and
what a file's owner can still change through the read only video fd, since
Landlock has no right for it: its mode (`chmod`, `fchmod`, `fchmodat`,
`fchmodat2`), group (`chown`, `fchown`, `lchown`, `fchownat`), times
(`utime`, `utimes`, `futimesat`, `utimensat`), xattrs (`removexattr`,
`lremovexattr`, `fremovexattr`, `removexattrat`), and its inode flags
(`ioctl` with `FS_IOC_SETFLAGS`, `FS_IOC32_SETFLAGS`, `FS_IOC_FSSETXATTR`
or `FS_IOC_ENABLE_VERITY`, compared on the request's low 32 bits, as the
kernel reads it). `ftruncate` and `fallocate` stay allowed: the frame
memfds need them, and Landlock already stops them on the video. The
flake check `isla-wallpaper-player-fuzz` also runs `fuzz/seccomp_test.cpp`,
which installs this filter and checks each of these fails with `EPERM`
and that what the modes use (`fstat`, `mmap`, `memfd_create`, `ftruncate`
and `fallocate` on a memfd, its seals) still works. Before the filter,
`main` sets `RLIMIT_RTPRIO` and `RLIMIT_CORE` to 0 (`src/sys/limits.cpp`);
the memory and task caps are the scope's alone.
`personality` other than the query (`0xffffffff`; nothing in the player
calls it, strace of Play with NVDEC and of Preview), and `clone` without
`CLONE_THREAD`; `clone3` returns `ENOSYS` (glibc falls back to `clone`,
whose flags the filter can read); `socket` and `socketpair` for any
family but `AF_UNIX` return `EAFNOSUPPORT`. Syscalls of another
architecture kill the process. NVDEC (CUDA) and NVIDIA's GL work under it.
It is a denylist: an allowlist built from strace runs is not done yet.

## Testing

`isla-wallpaper-headless` (the package's `passthru.headless`) is Isla's
side of the protocol with nothing on screen: it spawns the player
(optionally under `--wrap "$(tools/bwrap-player.sh --play 129)"`), checks
every packet with `checkForIsla`, the mode's intake and the fd kinds,
imports the dmabufs on its own EGL context on the same node (or maps the
memfd), waits on the render fences, releases with its own, reads the
player's stderr as Isla does (16 KiB a wakeup, 20 lines, then the pipe is
closed) and prints one summary line. With `--check` it reads the test
clips' frame counter and colour patches back (`tools/make-clips.sh`).
`tools/soak.sh` starts it N times in a row. `--mode view` with `--dump
FILE.ppm` writes View's picture out, `--mode export` with `--dump
FILE.pam` Export's with its alpha; `--mode watch` takes `--audio` (a
16 KiB pipe whose bytes it counts: `audio_rate` is the rate after the
first 2 s), `--loop` and `--script '1:pause,2:resume,2.5:seek=1000,3:speed=2000,4:loop=1,5:delay=-120000,6:mute'`
(seconds after the first frame; `mute` closes the sound pipe's read end,
as Isla does when no sound output starts: the player's writes then fail
with `EPIPE`, which mpv's `ao=pcm` ignores, and the video plays on), prints each `Position` on stderr and
their states in the summary (`P` playing, `p` paused, `E` ended, `S`
seeked).

The same build holds a hostile player for Isla's defences,
`isla-wallpaper-flood` (`passthru.flood`, whose `lib.getExe` is
`bin/isla-wallpaper-flood-frames`): after `Open` it sets up a legit pool
(Play: the player's GL code and dmabufs; Preview and Still: a sealed
memfd), then `bin/isla-wallpaper-flood-frames` sends valid `Frame`s (with
an already signalled fence in Play) as fast as the socket takes them, and
`bin/isla-wallpaper-flood-log` sends frames at 30 a second while writing
stderr as fast as it can. Point `ISLA_WALLPAPER_PLAYER` (or the headless
client) at either.

```bash
nix build .#isla-wallpaper-player .#isla-wallpaper-player.headless
tools/make-clips.sh /tmp/isla-player-clips 2560x1440:30:h264
isla-wallpaper-headless --device 129 --decoder cpu --size 2560x1440 --check \
  result/bin/isla-wallpaper-player /tmp/isla-player-clips/t2560x1440-30-h264.mp4
isla-wallpaper-headless --mode view --decoder cpu --size 2560x1440 --dump /tmp/view.ppm \
  result/bin/isla-wallpaper-player photo.jpg
isla-wallpaper-headless --mode export --decoder cpu --dump /tmp/export.pam \
  result/bin/isla-wallpaper-player photo.png
isla-wallpaper-headless --mode watch --device 129 --size 1920x1080 --preroll --audio --seconds 8 \
  --script '1:pause,2:resume,3:seek=500,4:speed=2000' result/bin/isla-wallpaper-player clip.mp4
```

The fuzz check `checks.x86_64-linux.isla-wallpaper-player-fuzz` runs a
libFuzzer harness (`fuzz/`) with a fixed seed and run count over both
ends' packet checks (every mode, `Control` and `Position` included), the
raw receive path and the player's `Session` state machine; over the probe
policy per mode and the picture fit; over real fds (memfds, eventfds, pipe
ends, 0 to 9 of them) sent into `receive` with any length, checking that
none leaks on any path; over Isla's `PlayIntake`, `SoftIntake`,
`ViewIntake`, `ExportIntake` and `WatchIntake`, checking each verdict
against their rules (one dmabuf `Buffers`, memfd only after the
`Fallback`, no unfenced dmabuf frame, the rate cap, View's single fitted
slot and frame, Export's single full-size `AB24` slot and frame, Watch's
buffers inside the box and its position cap); over real memfds of any
size and seals (and hugetlb ones when the kernel has hugetlbfs, else
skipped) through `isSealedMemfd`, `isFrozenMemfd` and `buffersFit`
(Isla's `Layout::from` check, `Exact` and `Within`); and over
`MediaMagic::sniff` (`proto/mediamagic.cpp`, the island's one parse of a
file's first bytes). Seeds: `play`, `fallback`, `preview`, `still`,
`view`, `export`, `watch`, `intake-play`, `intake-preview`, `intake-view`,
`intake-export`, `intake-watch`.
