# isla-native

The C++ QML modules for what runs every frame, one folder each.

Each folder builds one `Isla.*` module. A new module is a folder plus its `add_subdirectory` line in `CMakeLists.txt`. The modules stay out of Quickshell's build: a change there would rebuild Quickshell against a QtWebEngine output that the binary cache does not hold. The shell loads them by URL, so a missing module costs only its feature.

The package build runs no tests. They run in the flake check `isla-native`.

- Qt pin and binary cache: [`docs/qt.md`](../../docs/qt.md)

<!-- pages:start -->

## Modules

- [`viewer/`](viewer/README.md): The QML module that shows Isla Viewer's pictures and videos.
- [`wallpaper/`](wallpaper/README.md): The QML module for moving wallpapers: built-in shaders, videos and posters.

## Small folders

- `emoji/`: `Isla.Emoji`, the launcher's emoji search, parsed off the GUI thread.
- `fade/`: `Isla.Fade`, the theme's color crossfade.
- `graph/`: `Isla.Graph`, the System glance's live graphs, drawn as scene graph geometry and never on a Canvas.
- `i18n/`: `Isla.I18n`, the translation catalogs and the type that installs one ([`docs/i18n`](../../docs/i18n/README.md)).
- `ink/`: `Isla.Ink`, Annotate's strokes, the selection over the frozen screen (also Capture's) and the PNG export.
- `playback/`: `Isla.Playback`, Spotify's playback clock, lyric timeline and the items they move each frame.
- `probe/`: `Isla.Probe`, dev only: lists the pointer handlers an item holds.
- `scroll/`: `Isla.Scroll`, the long lists' row window and scroll thumb.
- `text/`: `Isla.Text`, the line height and raw text that TextEdit lacks, for the Scratchpad.
- `wave/`: `Isla.Wave`, loops, springs, tweens and the shader clock, all stepped by one window's frames so they wake no other window.

## Files

- `default.nix`: isla-native: Isla's C++ QML modules that live outside Quickshell's build, one directory per module.

<!-- pages:end -->
