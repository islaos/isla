# Isla's wallpaper

Isla draws the wallpaper itself while `modules.isla.wallpaper.enable` is on
(`ISLA_WALLPAPER=1`): one window per output on Hyprland's background layer
(`shell/wallpaper/WallpaperLayer.qml`, namespace `isla-wallpaper`), picked in
the Wallpaper and theme page (Super+Shift+W) or through `isla-wallpaper`.
This page covers moving wallpapers. Phase 1a ships shader wallpapers, phase
1b video files from the wallpaper folder, phase 2 Wallpaper Engine's
Workshop videos ("Workshop"); scenes are a later phase.

## Pieces

|Piece|What|
|---|---|
|`services/wallpaper/Wallpaper.qml`|the folder's images and videos, each output's still and moving wallpaper, picks (`set`, `setMotion`, `setShaderRate`, `stepAmong`), the poster hand-off (`posterReady`)|
|`services/wallpaper/WallpaperActivity.qml`|whether each output's moving wallpaper plays (`playing(output)`, `reason(output)`, `stopped`, `hold`)|
|`services/wallpaper/Shaders.qml`|the built-in shaders: names, titles, light and dark colors, the poster key|
|`services/wallpaper/Videos.qml`|which sources are videos, the Decoder and Limit to 30 fps settings, the videos that cannot play this session (`broken`)|
|`wallpaper/WallpaperLayer.qml`, `WallpaperSlot.qml`|two slots, each an image, a shader or a video, crossfaded on the GPU|
|`wallpaper/WallpaperPoster.qml`|the poster of the output's shader, written once per key (a video's comes from its slot)|
|`wallpaper/PlaybackGroup.qml`|the picker's Playback group: why it is paused, Frame rate (shaders), Decoder and Limit to 30 fps (videos), Pause behind windows|
|`wallpaper/shader/`|ShaderKit (NativeShader loaded by URL), NativeShader (Isla.Wallpaper's shader, and Isla.Wave for the clock), the picker's ShaderTile|
|`wallpaper/video/`|VideoKit (NativeVideo and NativeTile loaded by URL), NativeVideo (VideoWallpaper and its poster), NativeTile (VideoCheck and VideoPreview), the picker's VideoTile and VideoBadge|
|`packages/isla-native/wallpaper/`|`Isla.Wallpaper`: `PosterWriter`, the shaders as `.qsb` built by the pinned Qt's `qsb`, and the video items (`VideoWallpaper`, `VideoPreview`, `VideoCheck`) with the player's launch, its packets and the dmabuf import|
|`packages/isla-native/wave/`|`Isla.Wave`'s `ShaderClock`, on its window's `WindowClock`|
|`packages/isla-wallpaper-player/`|the sandboxed decoder: libmpv on a surfaceless EGL context, frames out as dmabufs; its protocol in `proto/` (both sides compile it) and `PROTOCOL.md`|
|`services/workshop/WorkshopSource.qml`|Wallpaper Engine's subscribed items from Steam's libraries (isla-system's `workshopLibrary`): which play, why the rest cannot, its library when unmounted; watched while shown|
|`services/workshop/Workshop.qml`, `workshop/`|the Steam Workshop page: QueryFiles searches through isla-system, previews, Get in Steam, the key form (`control/forms/KeyForm.qml`, shared with Wallhaven)|
|`wallpaper/picker/`|the picker's grid (`PickerGrid`) and its local search (`FindField`, `find.js`): every entry's lower case words made once per listing (isla-system's `search` for Workshop items), the query applied 100 ms after the last key, and the grid's rows a ListModel moved, inserted and removed in place, so a tile still shown keeps its delegate (a video's check never runs again); the Workshop source's empty states and notice (`WorkshopNote`) and the tile of an item Isla does not play (`OffTile`)|

## State

`state.json` (IslaState's island prefs):

- `wallpapers[output]`: always a still. For an image, the image; for a moving
  wallpaper, its poster once written. The lock screen (`LockWallpaper`,
  `LockBakes`, `lock-bake.sh`) and matugen (`paletteImage`) read only this,
  so they work unchanged.
- `wallpaperMotion[output]`: `{kind, source, poster}`; absent means a
  still. `kind` `"shader"` (source `shader:<name>`) or `"video"` (source the
  file's absolute path). A Workshop video is a `"video"` too, its source
  `<library>/steamapps/workshop/content/431960/./<id>/<file>` ("Workshop"):
  the layer, the lock, the posters and Videos' checks treat it as any
  video, and the `/./` keeps it inside its item.
- `wallpaperPauseBehindWindows` (default true).
- `wallpaperShaderRate`: `24`, `30` (default), `60` or `"display"`, one for
  every shader. An older per-wallpaper `fullRate: true` becomes
  `"display"` (`services/state/migrate.js`).
- `wallpaperShaderSpeed`: `1` (default), `2`, `4` or `8`, how many times
  its own pace every shader moves; ShaderClock's `speed` scales each step,
  so a change keeps the picture and moves only its pace.
- `wallpaperVideoDecoder`: `"auto"` (default), `"gpu"` or `"cpu"`, one for
  every video ("Videos", the decode policy).
- `wallpaperVideoCap`: Limit to 30 fps (default false: each video plays at
  its own rate).

Picking an image clears that output's moving wallpaper; picking a shader
or a video keeps the still under it until the poster is written, then the
poster takes its place, and becomes the palette's image when the pick
aimed at that output or the palette read the still it replaces.

## Shaders

Sixteen, in three families, each a source under
`packages/isla-native/wallpaper/shaders/<family>/`:

- maps: Tide (contour layers), Isobar (pressure lines around drifting
  highs and lows), Gale (streamlines of a wind chart, a glint gliding
  along each), Relief (stepped elevation tints, contours and a circling
  hillshade) and Papercut (stacked cut paper, each sheet shading the
  next);
- fields: Agate (warped stone bands and veins), Halftone (two dot screens
  swelling and fading), Reeded (fluted glass over drifting lights), Drift
  (domain-warped noise), Aurora (three swaying curtains) and Mesh (four
  wandering pools of color);
- scenes: Range (mountain ridges in parallax), Dune (crests and wind
  ripples), Swell (woodblock waves rolling in), Dusk (a stepped sunset,
  its reflection shimmering) and Orbit (an orrery of slow planets).

Each is a `ShaderEffect` over four colors, preset for light and for dark
to sit with the ADW palette. They never take the live palette: the poster
becomes matugen's image, so palette colors would feed back into the
palette. The families are folders only: the resources stay flat
(`qrc:/isla/wallpaper/shaders/<name>.frag.qsb`, OUTPUTS in the
CMakeLists), so a shader is found by its name.

A shader is a pure function of its pixel and `time` (seconds, growing
without bound): no textures, no feedback, one pass, so the hidden copy
drawn at time 0 is the poster exactly. Their pace is set against Tide's: a
few percent of the screen changing each second, lines one pixel wide at
any size (`fwidth`), the same 8-bit dither against banding.

The clock (`ShaderClock`, in Isla.Wave) steps through its window's
`WindowClock`, never Qt's animation timer: with the simple animation
driver any animation there makes every window render each frame
(`docs/qt.md`, "The animation driver"). Below the display's rate each step
is a `WindowClock` wake: a precise timer, between frames, writes `time`;
the write dirties the effect, which asks its own window for one frame,
and nothing is asked between steps. (Written inside a frame, on
`afterAnimating`, the dirty item would ask for a second, empty frame per
step.) When a whole number of refreshes lands within 5% of the rate, the
clock keeps that cadence and rounds each step to whole refreshes, so the
values stay even: 30 is 31 fps on 155 Hz (every 5th) and 30 on 240 (every
8th), 24 is every 10th refresh on 240 Hz, 60 every 4th. Otherwise (24 and
60 on 155 Hz) it steps at the rate asked, the frames land on uneven
refreshes, and each step adds the time that really passed, so the motion
keeps its speed. Display attaches to the clock's frames instead, as
Isla.Wave's loops do. A window Qt unexposes (no frame callbacks for
100 ms: a monitor off, a game scanned out) stops the clock until it is
exposed.

Posters: `$XDG_CACHE_HOME/isla/wallpaper/posters/<sha256 of key>.png`, the
key naming the shader, light or dark and the pixel size
(`shader:drift:light:2560x1440:1`). A hidden copy of the shader at time 0
is grabbed (`grabToImage`) and the PNG written on Qt's thread pool through
`QSaveFile` (its own temporary file, renamed into place). A light and dark
switch or a new size draws a new poster; an existing file is reused.
Each key gets its own shader instance, never changed after its grab is
asked (a grab draws the item as it is at the next frame); an instance
dropped before that frame drops its grab too. One write per path for the
whole process: two outputs of one size share a key, and the second waits
for the first's result; the grab, and its full-size image, is let go as
the job ends. Every change to the wallpaper's settings (a pick, the
posters, the frame rate, Pause behind windows) goes through
`Wallpaper.write`: the keys change together and state.json is written
once, synchronously. Changed key by key, each change started an
asynchronous write, and a change landing while one was under way was
read back over.

Without Isla.Wallpaper on `QML_IMPORT_PATH` the picker offers no shaders,
`isla-wallpaper shader` answers that they are off, and each output shows
its still.

The picker's shader tiles draw the same shaders, still at time 0 (a
still costs nothing), and run their clock only under the pointer. The
shader rounds the tile's corners itself (`radius`, a mask in the same
pass), so no clipping layer renders it twice: each step costs the island's
window one frame, about 31 a second while the pointer rests on a tile.

## Videos

mp4, webm and mkv files in the wallpaper folder, picked in the Videos
source or with `isla-wallpaper video <path> [output]`. Isla never decodes
them itself: `isla-wallpaper-player` (`packages/isla-wallpaper-player`,
`ISLA_WALLPAPER_PLAYER`) does, in a sandbox, and hands back frames.

**The player.** libmpv's render API on a surfaceless EGL context, on the
render node Qt draws with (`EGL_EXT_device_query` on Qt's display, else
the node whose driver matches the EGL vendor). It renders each frame at
the output's pixel size (cropped to fill) into one of three GL textures
exported as dmabufs (`EGL_MESA_image_dma_buf_export`), and sends its index
with a sync_file that signals when the render is done. `VideoWallpaper`
imports the three once as EGLImages on Qt's render thread. A frame goes
to the render thread only once its fences signal: its sync_file merged
with the dmabuf's implicit write fence (`DMA_BUF_IOCTL_EXPORT_SYNC_FILE`),
watched by a socket notifier on the GUI thread (`FenceWait`), so nothing
waits anywhere; the render is usually done before the packet arrives.
The buffer it replaced goes back with a fence of Isla's own once the frame
that replaced it is queued, so the player's GPU waits on Isla's reads and
nothing is copied. If the import fails, the player is asked for the
fallback: it draws the picture it holds into a sealed memfd at once, then
every frame the same way, uploaded by Isla (one copy each way, about four
times the CPU; `ISLA_VIDEO_NO_DMABUF=1` forces it for testing). Frames
come at the video's own rate on mpv's clock, never at the monitor's; Limit
to 30 fps skips frames above 30 (60 fps content becomes an even 30). The
protocol is fixed 72 byte packets over a `SOCK_SEQPACKET` pair with fds
by `SCM_RIGHTS` (`proto/wallproto.h`, `PROTOCOL.md`); both sides check
every packet, and Isla also checks their order (`proto/intake.h`: one
dmabuf `Buffers`, a memfd one only after its `Fallback`, a fence on every
dmabuf frame, at most twice the video's rate); anything else kills the
player. Isla handles at most 16 packets and 16 KiB of its log per event
loop turn, and closes the log after 20 lines or 64 KiB, so a flooding
player cannot hold the GUI thread.

**How a pause works.** The player runs only while it has something to
show. A pick starts it prerolled: it draws the first frame and holds; the
slot fades in on it, the poster is grabbed from it, and only then, with
that frame on screen, does `Play` go out. A pause
(any reason below) ends the player at once: its decoder, its GPU context
and its VRAM go, and the frame on screen stays (the imported buffer
outlives the process; the two other buffers are freed). Playing again
starts a new player at the time the last one stopped, prerolled, so the
picture continues where it was. A window Qt unexposes (a monitor off, a
game scanned out) stops it too. A game (`stopped`) unloads the video, so
its last buffer goes too, and the poster crossfades in.

**Restarts.** A player that ends without being asked (a crash, a
malformed packet, no frame 15 s after its start) restarts after 1, 4 and
15 s, then the video is marked broken for the session and the output
shows its still. An error the player reports (not a video, too large,
unsupported, damaged, no GPU) is final at once; picking the video again
tries again. A new source always gets a new video item, so a poster grab
of the old one dies with it.

**The decode policy** (Decoder, `wallpaperVideoDecoder`). NVDEC keeps the
NVIDIA card in P2 while it decodes, about 12 W more board power, where
software decoding keeps it in P3 but costs 28 to 37% of a core at 1440p30
(the phase 0 spike). Graphics card is `hwdec=nvdec` (zero copy through the
CUDA interop; it falls back to software without NVDEC, and a stream NVDEC
refuses, 4:4:4 or 10-bit H.264 say, is set up again without the interop,
so the card leaves P2 and the Playback group says processor). Processor is
`hwdec=no` with `gpu-hwdec-interop=no`, so mpv never opens a CUDA context.
Automatic decides per video from its probe: the processor for H.264, VP8
and VP9 up to a pixel rate threshold, the graphics card above it. The
threshold waits for the processor's package power (RAPL, root only), so
Automatic is the graphics card for now. The Playback group's first row
says what decodes the video shown.

**Posters.** A video's poster is its first frame on screen, grabbed from
its slot (`PosterWriter`) while the player holds the preroll, keyed by the
file's identity (device, inode, size, modification time) and the output's
size: an edited file gets a new one.

**The picker.** `VideoCheck` asks a Still player once per file for its
facts and first frame at 400x225; Isla encodes the thumbnail itself
(`$XDG_CACHE_HOME/isla/wallpaper/videos/<sha256>.png`, with a `.json` of
the facts or the error), one check at a time for the whole process. A
tile shows checking (the loading bar), the thumbnail, or why it cannot
play, and is then not pickable. Under the pointer a Preview player decodes
the first 2 s at 320x180 on the processor into a memfd once, then loops
them from memory; the tile fades the preview in over the thumbnail and out
when the pointer leaves, when the player ends at once. Neither mode opens
a GPU node.

Without Isla.Wallpaper or the player the picker has no Videos source,
`isla-wallpaper video` answers that videos are off, and a saved video
shows its still.

## Workshop

Wallpaper Engine (appid 431960) never runs: Isla never logs in to Steam,
never runs steamcmd, Proton or anything in an item. Steam downloads the
items the user subscribed to; Isla lists them and plays the `video` ones
through the same player as the folder's videos.

**The Workshop source** (Images, Shaders, Videos, Workshop; with the
player installed). isla-system's `workshopLibrary` (`PROTOCOL.md`,
"Workshop") reads `~/.local/share/Steam/steamapps/libraryfolders.vdf`
(Valve's KeyValues, at most 1 MiB), finds the libraries whose `apps` hold
431960, and lists every mounted library's
`steamapps/workshop/content/431960/<id>/`: `project.json` opened with
`O_NOFOLLOW` from the item's directory fd (the item's directory itself
opened with `O_NOFOLLOW`), at most 64 KiB, its `type`, `file`, `title` and
`tags`. A `video` item plays when its `file` is a relative path of plain
parts, every part opened without following a link, a regular mp4, webm or
mkv of at most 1 GiB. Its source is then
`<content dir>/./<id>/<file>`: Isla's native opener (`VideoFile`) opens the
content dir, then resolves everything after the `/./` with
`openat2(RESOLVE_BENEATH | RESOLVE_NO_SYMLINKS | RESOLVE_NO_MAGICLINKS |
RESOLVE_NO_XDEV)` as an `O_PATH` fd, and reopens it for reading only when
it is a regular file: the video is inside its item even if the tree
changed after the listing (a race, a planted link). Then the same checks
as any video (magic bytes, size) and the same sandbox. `scene`, `web` and
`application` items, and any item refused (no or damaged `project.json`,
a `file` that leaves the item or links out of it, a missing or too large
video), stay in the grid, greyed, with why (`OffTile`); never pickable.
Their `preview.jpg` or `preview.gif` is never read: a playable item's
thumbnail is its video's first frame from the sandboxed player.

While the source or the Workshop page shows, isla-system watches the
libraries (`workshopWatch`, `PROTOCOL.md`, "Watch"): inotify on the
content folder, every item folder and its subfolders, or, with nothing
subscribed yet or the drive not mounted, the nearest folder that exists
on the way, and the mount table. A first subscription, a finished
download, an item Steam updates in place, a video that arrives after its
item and a drive mounted or unmounted all list again by themselves, 0.8 s
after the last change; nothing polls. An unchanged listing (its `stamp`)
leaves the grid as it is. A library
that is not mounted (removable media) lists as unavailable: the source
says so in the grid's place, or in a line over the grid when other items
show; it is never an empty list. Empty states: Steam not installed,
Wallpaper Engine not installed, no items yet, its library unavailable.

**The Steam Workshop page** (Browse Workshop, the launcher, `isla-workshop
open {words}`). Searches go through isla-system's `workshopSearch`:
`IPublishedFileService/QueryFiles` on `api.steampowered.com` with the
user's own Steam Web API key, always appid 431960, required tags Video and
Everyone, excluded tags Scene, Web, Application, Questionable and Mature,
and isla-system drops any result the API let through anyway. Sorts:
Trending (`RankedByTrend`, 7 days), Most popular (total unique
subscriptions), Most recent (publication date); 24 a page, the next asked
for as the grid's last row shows. Previews come from Steam's CDN
(`images.steamusercontent.com`, `steamuserimages-a.akamaihd.net`) through
isla-system's curl rules (no redirects, at most 2 MiB, JPEG, PNG, GIF or
WEBP by content type and magic bytes, at most 2048x2048 by their header),
cached under `$XDG_CACHE_HOME/isla/workshop/`, and decoded by Qt's image
loader at the tile's size (a GIF shows its first frame). Get in Steam
hands `steam://url/CommunityFilePage/<id>` to `xdg-open` (the id checked
as digits): the Steam client shows the item, the user presses Subscribe,
Steam downloads it and the Workshop source lists it. Items already in
the libraries carry a check.

**The key.** QueryFiles takes the key as a query parameter, so it is
kept like Wallhaven's (the keyring through `secret-tool`, `service
isla-steam`; the key form says where to get one,
steamcommunity.com/dev/apikey) and reaches curl only inside the URL on
curl's stdin (`--config -`), never in argv, a log line, state or a file,
and only for `api.steampowered.com`. A search without a key answers
`noKey`, and the page opens the key form by itself.

## When it pauses

Hyprland keeps sending frame callbacks to a covered background layer, so
being covered never stops a shader by itself. These signals do, each an
event, nothing polled; the first that holds is the reason:

|Reason|Signal|Effect|
|---|---|---|
|`game`|GameMode's clients (isla-system's `gamemode` event), or any window Hyprland marks `content game`|every output; `stopped`: each shader and video is unloaded (a video's player and buffers with it, freeing its VRAM) and its poster crossfades in, until the game ends|
|`locked`|logind's LockedHint (`IslaSystem.locked`)|every output|
|`monitor-off`|Isla's own Turn off monitors, until the next input. isla-idle's monitors off is not mirrored (it follows D-Bus ScreenSaver inhibits, which Quickshell's idle monitor does not see): a monitor really off sends no frame callbacks, Qt unexposes the window and the clock stops by itself|every output|
|`power-saver`|power-profiles-daemon's profile (`Power.mode`)|every output|
|`reduced-motion`|Island settings, Reduced motion|every output|
|`paused`|Pause in the Playback group, or `isla-wallpaper pause`; not saved|that output|
|`fullscreen`|Pause behind windows: a fullscreen window (Hyprland mode 2, Super+Shift+F's `fullscreenstate 2 0`) on the monitor's workspace or the special workspace shown over it|that output|
|`maximized`|Pause behind windows: a maximized window there (mode 1, Super+F's `fullscreen 1`)|that output|
|`windows`|Pause behind windows: a tiled window there, which dwindle grows to fill the monitor; floating windows never pause|that output|

With Pause behind windows off, none of the last three pause. Floating,
fullscreen mode and content type come from `hyprctl clients` (`lastIpcObject`),
read again once per batch of `openwindow`, `changefloatingmode`,
`movewindowv2` and `fullscreen` events, and only while some output has a
moving wallpaper. With stills only, none of this runs. A paused shader
keeps its last frame on screen and costs nothing: no timer, no frames. A
paused video keeps its last frame too, and its player has exited.

## Security

Shaders download nothing and read no file: the four are compiled into
Isla.Wallpaper at build time, and nothing a user picks is ever compiled at
run time. The poster is written by Isla from its own pixels.

Videos and the later phases bring untrusted media, and keep it out of the
shell process (which holds the web apps' sessions, the polkit password
field and keyring access):

- **Phase 1b, video files** (mp4, webm, mkv from the wallpaper folder):
  decoded by `isla-wallpaper-player`, never in the shell. Isla opens the
  file from its folder's fd without following a link
  (`fstatat(AT_SYMLINK_NOFOLLOW)`, then `openat(O_NOFOLLOW)`), checks that
  it is a regular file of at most 1 GiB whose first bytes are ISO-BMFF (an
  mp4 or mov brand) or EBML (DocType webm or matroska), and hands over
  only the fd; the extension only lists it. The player runs in bubblewrap
  (`--unshare-all`, `--clearenv`, `--cap-drop ALL`, `--new-session`,
  `--die-with-parent`; the store read only, a private `/dev`, `/proc` and
  `/tmp`; no home, `/run/user`, Wayland, D-Bus, network or audio), and in
  Play mode only the render node (with Mesa, `/sys/dev/char` and the
  node's PCI directory too, read only) and, on NVIDIA, `/dev/nvidia0..N`,
  `nvidiactl` and `nvidia-uvm` (NVDEC needs them; never `nvidia-uvm-tools`
  or `nvidia-modeset`; the GPU driver staying reachable is the accepted
  risk). A systemd user scope caps it (MemoryMax 1G, MemorySwapMax 0,
  CPUQuota 200%, TasksMax 64), probed by running `true` in one, off the
  GUI thread, before the first player spawns. Without a user manager, in
  an isla-sandbox, or when the probe fails, the player runs in bubblewrap
  and seccomp alone, the island logs a warning, and the Playback group's
  first line says "Running without resource limits"; a failed probe is
  tried again after 1 minute, doubling up to 15. Refusing would leave such
  hosts (the sandbox among them) with no video at all, and the caps limit
  resources, not access. Before reading a packet the player applies
  Landlock (no writing, truncating, creating or removing files outside
  `/tmp`; so the video's fd cannot be reopened writable through
  `/proc/self/fd`) and its own seccomp filter on every thread
  (`PROTOCOL.md`). Landlock fails closed: with Landlock off (not built in,
  or switched off at boot) or older than Linux 6.2, no video plays ("Video
  needs Landlock" on the tile and in the Playback group) and the still
  stays. Decoder
  limits: no config or scripts, fd protocol only, the mov and matroska
  demuxers, h264, hevc, vp8, vp9 and av1, at most 7680x4320, 240 fps and
  6 h. Only pixels and checked numbers come back: dmabufs that must be
  dmabufs, sync_files that must be sync_files, memfds sealed against
  shrinking and as large as their slots, sizes equal to what Isla asked.
  The thumbnails are encoded by Isla from those pixels.
- **Phase 2, Wallpaper Engine's `video` items** from Steam's workshop
  folder (found through `libraryfolders.vdf`), played by the same helper;
  `project.json` capped, and its `file` opened beneath the item through
  no link ("Workshop"). The Workshop's previews reach Qt's image loader,
  as Wallhaven's thumbnails do, only after isla-system's size, type and
  dimension checks.
  Isla never launches Wallpaper Engine, Proton or anything in an item.
- **Isla Viewer's pictures and videos** (`shell/apps/viewer/`,
  `Isla.Viewer`): the same player and sandbox, in its View mode (a
  picture decoded once on the processor into one sealed memfd, then the
  player exits; the PNG, JPEG, WebP, GIF and AVIF demuxers and decoders
  for that mode only; the size read from the header before FFmpeg sees
  the file, at most 16384 a side and 64 megapixels, so a decompression
  bomb is refused before it is decoded) and its Watch mode (Play's
  sandbox, GPU node included, plus one inherited pipe the sound leaves
  through as raw 48 kHz PCM; the sandbox still has no audio socket, and
  Isla parses nothing in it). Isla opens each file as for a wallpaper,
  with the viewer's own size caps (pictures 256 MiB, videos 64 GiB) and
  the pictures' magic bytes. Edit hands Annotate the player's decoded
  pixels as an Isla-written PNG, except for a screenshot Isla saved
  itself, so Annotate's Qt image loader never parses a foreign file.
- **Phase 3, `scene` items**: opt-in, off by default, through
  linux-wallpaperengine in bubblewrap behind a Wayland filter that offers
  only what a background layer needs. `web` is not planned and
  `application` items are never run.

## Testing

`docs/sandbox.md`, "Moving wallpapers".
