# Isla.Wallpaper

The QML module for moving wallpapers: built-in shaders, videos and posters.

The shaders are compiled to `.qsb` at build time, and their clock is `Isla.Wave`'s `ShaderClock`. A video is decoded outside the shell by the sandboxed player. A poster is a cached still that stands for a moving wallpaper wherever a still is read, such as the palette and the lock screen.

- The screens: [`shell/wallpaper`](../../../shell/wallpaper/README.md)
- States, pause signals and security: [`docs/wallpaper`](../../../docs/wallpaper/README.md)

<!-- pages:start -->

## Modules

- [`src/video/`](src/video/README.md): The shell's side of the sandboxed player: it starts it, checks what it sends and shows its frames.

## Small folders

- `shaders/`: The built-in wallpaper shaders, drawn in the wallpaper's four colors.
- `tests/`: Tests of the fence wait and of the video file checks.

## Files

- `src/posterwriter.cpp`: PosterWriter: the poster's path from its key, the grab, the PNG written atomically on the thread pool, and one write per path across every writer.
- `src/posterwriter.h`: PosterWriter: a still of a moving wallpaper, grabbed from its item and written as a PNG off the GUI thread.

<!-- pages:end -->
