# Isla.Viewer

The QML module that shows Isla Viewer's pictures and videos.

Files are decoded only by the sandboxed `isla-wallpaper-player`: a picture through its View mode, a video or an animation through Watch, a full-size export through Export. The shell never decodes them itself. The sound arrives as raw PCM over a pipe and plays through `QAudioSink`, the only part of QtMultimedia used. Zoom, pan, the minimap and the seek position move in C++ with no binding per frame.

The player's client code comes from [`../wallpaper`](../wallpaper/README.md) and the window clock from `Isla.Wave`, both linked in as static libraries with hidden symbols.

- The player: [`PROTOCOL.md`](../../isla-wallpaper-player/PROTOCOL.md)
- The screens: [`shell/apps/viewer`](../../../shell/apps/viewer/README.md)

<!-- pages:start -->

## Small folders

- `src/feed/`: The way from a file and a player to frames on screen: the open off the GUI thread, the Watch link, the frame feed and the error names.
- `src/image/`: `ViewImage` for pictures, and the export of one to PNG at its own size.
- `src/minimap/`: `ViewMinimap`, the small picture that shows and moves the zoomed view.
- `src/port/`: `ViewPort`, zoom and pan, with its geometry and input.
- `src/progress/`: `ViewProgress`, the play position along the seek bar.
- `src/video/`: `ViewVideo`, its sound sink and a dev probe of sound to picture sync.
- `tests/`: Tests of the file checks and of the viewport's math.

<!-- pages:end -->
