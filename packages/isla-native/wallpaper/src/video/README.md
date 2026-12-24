# Video client

The shell's side of the sandboxed player: it starts it, checks what it sends and shows its frames.

`Isla.Viewer` links the same code. Isla opens the file itself, checks its type and size, and passes only the descriptor, so the player has no path to it. It reads no more than the first 64 bytes: parsing media in the shell is what the sandbox is there to avoid. Frames arrive as dmabufs with fences, and the render thread never waits on a fence.

- Packets and modes: [`PROTOCOL.md`](../../../../isla-wallpaper-player/PROTOCOL.md)

<!-- pages:start -->

## Small folders

- `player/`: The player as a process: the checked file, the socket and its packets, and the fence waits.
- `render/`: Frames as Qt Quick textures on the render thread: EGL import, buffer sets and releases.
- `sandbox/`: The launch in bubblewrap and a systemd scope with resource caps.

## Files

- `videocheck.cpp`: VideoCheck: the cache lookup, the one-at-a-time queue of Still players, the thumbnail copied out of the memfd and written as PNG and JSON off the GUI thread.
- `videocheck.h`: VideoCheck: whether the picker can offer a video, and its thumbnail: the sandboxed player probes it and draws its first frame once, cached by the file's identity.
- `videopreview.cpp`: VideoPreview: the Preview player started and stopped with `active`, its memfd slots mapped and the named slot uploaded on the render thread.
- `videopreview.h`: VideoPreview: a picker tile's hover preview, the video's first 2 s at 320x180 that the sandboxed player decodes once on the processor and then loops from memory.
- `videowallpaper.cpp`: VideoWallpaper: its properties, when a player should run (refresh), the window's exposure, the render pass and what it reports back.
- `videowallpaper.h`: VideoWallpaper: a video file as one output's wallpaper, decoded by the sandboxed isla-wallpaper-player and shown from its dmabufs; a pause ends the player and keeps the last frame.
- `videowallpaperplayer.cpp`: VideoWallpaper's player side: Open with the checked file, every packet through PlayIntake, frames handed on once their fences signal, Error and unexpected ends with their restarts.

<!-- pages:end -->
