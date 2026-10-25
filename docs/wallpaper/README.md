# Isla's wallpaper

Isla draws the wallpaper itself while `modules.isla.wallpaper.enable` is on
(`ISLA_WALLPAPER=1`): one window per output on Hyprland's background layer
(`shell/wallpaper/WallpaperLayer.qml`, namespace `isla-wallpaper`), picked in
the Wallpaper and theme page (Super+Shift+W) or through `isla-wallpaper`.
This page covers moving wallpapers. Phase 1a ships shader wallpapers; video
files and Wallpaper Engine's items are later phases, below.

## Pieces

|Piece|What|
|---|---|
|`services/wallpaper/Wallpaper.qml`|the folder's images, each output's still and moving wallpaper, picks (`set`, `setMotion`, `setShaderRate`, `stepShader`), the poster hand-off (`posterReady`)|
|`services/wallpaper/WallpaperActivity.qml`|whether each output's moving wallpaper plays (`playing(output)`, `reason(output)`, `stopped`, `hold`)|
|`services/wallpaper/Shaders.qml`|the built-in shaders: names, titles, light and dark colors, the poster key|
|`wallpaper/WallpaperLayer.qml`, `WallpaperSlot.qml`|two slots, each an image or a shader, crossfaded on the GPU|
|`wallpaper/WallpaperPoster.qml`|the poster of the output's shader, written once per key|
|`wallpaper/shader/`|ShaderKit (NativeShader loaded by URL), NativeShader (the only file importing Isla.Wallpaper, and Isla.Wave for the clock), the picker's ShaderTile and PlaybackGroup|
|`packages/isla-native/wallpaper/`|`Isla.Wallpaper`: `PosterWriter`, the shaders as `.qsb` built by the pinned Qt's `qsb`|
|`packages/isla-native/wave/`|`Isla.Wave`'s `ShaderClock`, on its window's `WindowClock`|

## State

`state.json` (IslaState's island prefs):

- `wallpapers[output]`: always a still. For an image, the image; for a moving
  wallpaper, its poster once written. The lock screen (`LockWallpaper`,
  `LockBakes`, `lock-bake.sh`) and matugen (`paletteImage`) read only this,
  so they work unchanged.
- `wallpaperMotion[output]`: `{kind: "shader", source: "shader:<name>",
  poster}`; absent means a still. `kind` will also be `"video"` (source an
  absolute path) and `"workshop"` (`workshop:<id>`).
- `wallpaperPauseBehindWindows` (default true).
- `wallpaperShaderRate`: `24`, `30` (default), `60` or `"display"`, one for
  every shader. An older per-wallpaper `fullRate: true` becomes
  `"display"` (`services/state/migrate.js`).

Picking an image clears that output's moving wallpaper; picking a shader
keeps the still under it until the poster is written, then the poster
takes its place, and becomes the palette's image when the pick aimed at
that output or the palette read the still it replaces.

## Shaders

Drift (domain-warped noise), Aurora (three swaying curtains), Mesh (four
wandering pools of color) and Tide (contour layers). Each is a `ShaderEffect`
over four colors, preset for light and for dark to sit with the ADW palette.
They never take the live palette: the poster becomes matugen's image, so
palette colors would feed back into the palette.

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

## When it pauses

Hyprland keeps sending frame callbacks to a covered background layer, so
being covered never stops a shader by itself. These signals do, each an
event, nothing polled; the first that holds is the reason:

|Reason|Signal|Effect|
|---|---|---|
|`game`|GameMode's clients (isla-system's `gamemode` event), or any window Hyprland marks `content game`|every output; `stopped`: each shader is unloaded and its poster crossfades in, until the game ends|
|`locked`|logind's LockedHint (`IslaSystem.locked`)|every output|
|`monitor-off`|Isla's own Turn off monitors, until the next input. hypridle's monitors off is not mirrored (it follows D-Bus ScreenSaver inhibits, which Quickshell's idle monitor does not see): a monitor really off sends no frame callbacks, Qt unexposes the window and the clock stops by itself|every output|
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
keeps its last frame on screen and costs nothing: no timer, no frames.

## Security

Shaders download nothing and read no file: the four are compiled into
Isla.Wallpaper at build time, and nothing a user picks is ever compiled at
run time. The poster is written by Isla from its own pixels.

The later phases bring untrusted media, and keep it out of the shell
process (which holds the web apps' sessions, the polkit password field and
keyring access):

- **Phase 1b, video files** (mp4, webm, mkv from the wallpaper folder):
  decoded by `isla-wallpaper-player`, a helper in bubblewrap with no
  Wayland, network, home or D-Bus, under a memory and CPU capped scope and
  a seccomp filter. Isla opens the file, checks its magic bytes and size,
  and hands over only the fd; the helper hands back dmabufs and RGBA
  posters with checked sizes. Decoder limits: no config or scripts, fd
  protocol only, mov and matroska demuxers, h264, hevc, vp8, vp9 and av1.
- **Phase 2, Wallpaper Engine's `video` items** from Steam's workshop
  folder (found through `libraryfolders.vdf`), played by the same helper;
  `project.json` capped and its `file` resolved inside the item's folder.
  Isla never launches Wallpaper Engine, Proton or anything in an item.
- **Phase 3, `scene` items**: opt-in, off by default, through
  linux-wallpaperengine in bubblewrap behind a Wayland filter that offers
  only what a background layer needs. `web` is not planned and
  `application` items are never run.

## Testing

`docs/sandbox.md`, "Moving wallpapers".
