# isla-wallpaper-player protocol

Fixed-size binary packets over an `AF_UNIX` `SOCK_SEQPACKET` socket, one
packet per datagram, fds by `SCM_RIGHTS`. Isla (`Isla.Wallpaper`'s
`VideoWallpaper`, `packages/isla-native/wallpaper/src/video/`) starts one
player per video it shows, in the sandbox below, with the socket on fd 3.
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
`SoftIntake`, `RateLimit`); the player obeys them, and a player that
breaks them is killed:

- Play: `Ready` once, before the one dmabuf `Buffers` of `kPool`; a memfd
  `Buffers` only once, after Isla's `Fallback`, of `kPool` slots with a
  stride of `width * 4`; every dmabuf `Frame` carries its sync_file, a memfd
  `Frame` none.
- Preview and Still: `Ready` once, then one memfd `Buffers` (Still: 1 slot;
  Preview: 1 to 60) with rows of `width * 4` rounded up to 64 bytes, then
  unfenced `Frame`s.
- At most `2 * fps + 4` frames in any one second window (fps from `Ready`,
  30 when 0; at most 30 for Preview and Still).

```
Isla -> player   Open{mode, decoder, width, height, flags, device, timeUs} + video fd
                 Play | Release{index} [+ sync_file] | Fallback | Quit
player -> Isla   Ready{width, height, code, decoder, fpsMilli, timeUs}
                 Buffers{mode, width, height, stride, offset, fourcc, modifier, index} + fds
                 Frame{index, timeUs} [+ sync_file]
                 Error{code, width, height, fpsMilli, timeUs}
```

## Open

The first packet, and only once; anything else first, or a second `Open`,
is `ErrorInternal`. Its fd is the video, opened by Isla read only (a
regular file: the sandbox has no path to it). `width` and `height` are the
size the player renders at: the output's pixels for Play, 320x180 for
Preview, 400x225 for Still. The picture keeps its aspect and is cropped to
fill that size. `timeUs` is where to start. `decoder` is Auto, Gpu or Cpu
(Decoders below); `device` is the render node's minor (`/dev/dri/renderD<device>`)
in Play mode, 0 otherwise. `flags`: `kFlagCap30` (at most about 30 frames
a second) and `kFlagPreroll` (Play only: the first frame, then wait for
`Play`).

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

## Memfds

Every memfd is sealed against shrinking and growing (`F_SEAL_SHRINK |
F_SEAL_GROW | F_SEAL_SEAL`), so Isla's mapping never faults, and holds
`count` slots of `stride * height` bytes, slot `i` at `i * stride * height`.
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
demuxer whitelist refuses (`ErrorNotVideo`).

| Code | When |
|---|---|
| `ErrorNotVideo` (1) | no video track, or not ISO-BMFF (mp4, mov) or Matroska (mkv, webm) |
| `ErrorTooLarge` (2) | above 7680x4320, 240 fps or 6 h |
| `ErrorUnsupported` (3) | codec other than h264, hevc, vp8, vp9, av1 |
| `ErrorDecodeFailed` (4) | mpv ended the file in error, or no frame came out |
| `ErrorGpuUnavailable` (5) | Play: no EGL device for the render node, no context, no dmabuf export or fences |
| `ErrorInternal` (6) | a malformed or out of order packet from Isla, or anything else |
| `ErrorKernel` (7) | sent first thing, before Open, by a kernel without Landlock or with its ABI below 3 (Linux 6.2, the truncate right); the player exits 1 |

Every `Error` after the probe carries what it found in `width`, `height`,
`fpsMilli` and `timeUs` (the duration), 0 where unknown, so Isla can say
which limit was crossed. The player exits 1 after `Error`.

## Decoders

`Open.decoder`, in Play mode (Preview and Still always use the processor):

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
menu), `audio=no`, `sid=no`, `osd-level=0`, no font provider (no libass or
fontconfig), no external files, `vo=libmpv`, `keepaspect=yes` with
`panscan=1.0` (crop to fill), `video-latency-hacks=yes` (no 242 ms stall at
each loop wrap), `vd-lavc-threads=4`, `loop-file=inf` in Play. libavformat
gets `protocol_whitelist=fd`, `format_whitelist=mov,matroska` (a whitelist
entry matches any of a demuxer's names: `mov,mp4,m4a,3gp,3g2,mj2` and
`matroska,webm`) and a `codec_whitelist` of the allowlisted decoders for
its stream probing. mpv reads the video from the fd `Open` carried
(`fd://N`). `ISLA_PLAYER_MPV_LOG=1` in the environment turns on mpv's verbose
log (debugging only); otherwise only mpv's errors reach stderr.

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
observed properties, `mpv_command_async`). 50 software-decode starts in a
row, plain and in the sandbox, all delivered frames (`tools/soak.sh`).

## The sandbox

Isla runs the player as (`tools/bwrap-player.sh` prints the same for tests):

```
systemd-run --user --scope --quiet --collect -p MemoryMax=1G -p MemorySwapMax=0 -p CPUQuota=200% -p TasksMax=64 --
bwrap --unshare-all --die-with-parent --new-session --cap-drop ALL --clearenv
  --ro-bind /nix/store /nix/store --dev /dev --proc /proc --tmpfs /tmp
  # Play mode only:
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
`$HOME`, `/run/user`, Wayland, network or D-Bus, and no other path. Preview
and Still need no device, no `/sys` and no `/run/opengl-driver`.

First thing in `main`, before reading any packet, the player applies a
Landlock ruleset (`src/sys/landlock.cpp`), then its seccomp filter.

Landlock handles every write-like file access (writing, truncating,
creating, removing, renaming across directories) and allows them only
beneath `/tmp` (the sandbox's tmpfs), plus opening device nodes beneath
`/dev` for writing (the GPU's). Reads are not restricted. So the video fd,
opened read only by Isla, cannot be reopened writable through
`/proc/self/fd/<n>` (that resolves to the file's path, outside both), and
nothing outside `/tmp` is written. On ABI 6 and later it also scopes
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
`syslog`, `vmsplice`, `name_to_handle_at`, `open_by_handle_at`),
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
`tools/soak.sh` starts it N times in a row.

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
```

The fuzz check `checks.x86_64-linux.isla-wallpaper-player-fuzz` runs a
libFuzzer harness (`fuzz/`) with a fixed seed and run count over both
ends' packet checks, the raw receive path and the player's `Session` state
machine; over real fds (memfds, eventfds, pipe ends, 0 to 9 of them) sent
into `receive` with any length, checking that none leaks on any path; and
over Isla's `PlayIntake` and `SoftIntake`, checking each verdict against
their rules (one dmabuf `Buffers`, memfd only after the `Fallback`, no
unfenced dmabuf frame, the rate cap).
