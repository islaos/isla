# isla-wallpaper-player

The sandboxed C++ decoder for pictures and videos.

The shell starts one per file, inside bubblewrap, with a socket and the file already open. The player applies its own Landlock and seccomp rules before it reads anything, then `Open` picks the mode: the live wallpaper, a picker preview or still, or Isla Viewer's view, export and watch. It decodes with libmpv and returns frames as dmabufs or a sealed memfd.

The packet checks in `proto/` are compiled by both sides. The fuzz pass over them is the flake check `isla-wallpaper-player-fuzz`.

- Packets, modes, limits and errors: [`PROTOCOL.md`](PROTOCOL.md)
- The shell's client: [`isla-native/wallpaper/src/video`](../isla-native/wallpaper/src/video/README.md)

<!-- pages:start -->

## Small folders

- `fuzz/`: The libFuzzer harness, its seeds and the seccomp test.
- `proto/`: The packets, the checks and the file type sniff that the player and the shell share.
- `src/core/`: Pure rules: the session state machine, limits, codec allowlists and the frame cap.
- `src/gl/`: The GPU side of playback: a surfaceless GL context, the dmabuf pool and fences.
- `src/media/`: libmpv: the options per mode, the probe before decoding and the picture header reader.
- `src/modes/`: One loop per mode that `Open` can name.
- `src/sys/`: The socket, the memfds and the player's own limits: seccomp, Landlock and resource limits.
- `tools/`: The headless client, a hostile test player and scripts for test clips and soak runs.

## Files

- `default.nix`: isla-wallpaper-player: decodes a video wallpaper outside the shell, in bubblewrap with its own seccomp filter, and hands Isla frames as dmabufs (or a memfd) over a socket (PROTOCOL.md).
- `src/main.cpp`: isla-wallpaper-player: decodes one video or picture for Isla out of process; Landlock and seccomp first, then Open on fd 3 picks the mode.

<!-- pages:end -->
