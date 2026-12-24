# Wallpaper

The wallpaper layer (images, shaders and videos) and its picker.

`shell.qml` creates a `WallpaperLayer` per output while Isla draws the wallpaper. The layers and the picker only draw: the picks and the reasons to pause live in `services/wallpaper/`.

The shader and video code is loaded by URL, so a missing native module costs only the moving wallpapers. Videos are decoded in a sandboxed process, never in the shell.

- Design, state and security: [`docs/wallpaper`](../../docs/wallpaper/README.md)
- The video decoder: [`packages/isla-wallpaper-player`](../../packages/isla-wallpaper-player/README.md)
- The native module: [`packages/isla-native/wallpaper`](../../packages/isla-native/wallpaper/README.md)

<!-- pages:start -->

## Small folders

- `picker/`: The picker's grid, local search, tiles and buttons.
- `shader/`: The shader wallpaper and its picker tile.
- `video/`: The video wallpaper and its picker tile.

## Files

- `PlaybackGroup.qml`: The Wallpaper page's Playback group: whether the target's moving wallpaper plays and why not, Pause or Play by hand; the shaders' frame rate, or the videos' decoder and 30 fps cap; and Pause behind windows.
- `WallpaperIpc.qml`: The `isla-wallpaper` IPC target: the Wallpaper page (Super+Shift+W), setting an output's image, shader or video, next, previous and random, pausing and playing a moving wallpaper.
- `WallpaperLayer.qml`: One output's wallpaper on Hyprland's background layer: an image decoded once at the output's size, a shader or a video wallpaper, a change crossfaded on the GPU, and the moving wallpaper's poster.
- `WallpaperPage.qml`: The Control center's Wallpaper and theme page, 640 wide: the wallpaper picker, then the Appearance group.
- `WallpaperPicker.qml`: The Wallpaper page's picker: Images, Shaders, Videos or Workshop, the monitors it sets, the local search, the grid, the Playback group, and Previous, Next, Random and Browse Wallhaven or Browse Workshop.
- `WallpaperPoster.qml`: A moving wallpaper's poster for one output: the shader drawn once at time 0 at the output's size, never on screen, written to the posters cache and handed to Wallpaper.
- `WallpaperSlot.qml`: One of a wallpaper layer's two slots: an image decoded at the output's size, a shader wallpaper or a video wallpaper; `ready` once it can be shown.

<!-- pages:end -->
