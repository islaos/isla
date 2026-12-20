# Isla's Qt stack

The island's web views (WhatsApp, Slack) run on QtWebEngine inside
Quickshell. Upstream QtWebEngine never tells Chromium's compositor the
screen's refresh rate, so every view ran at 60 fps on any monitor.
`packages/qtwebengine-vsync` patches it (one call in
`RenderWidgetHostViewQt::updateScreenInfo`, see the patch's header), and
a second patch keeps a view alive across windows on the threaded render
loop (below). It also patches Qt Quick (qtdeclarative) so an empty `Text`
stops costing every move of the island (below). It returns the Qt 6 scope
with those; Quickshell, the dictionary converter and everything else that
loads QtWebEngine build against it.

The island itself (plain Qt Quick) had the same symptom for two other
reasons, both fixed by `Env` pragmas in `shell.qml`.

## The render loop

Qt Quick advances animations per frame only on its threaded render loop.
The basic loop (`QSGGuiThreadRenderLoop`) installs no animation driver,
so animations tick on `QUnifiedTimer`'s 16 ms timer: 62 fps on any
monitor. A web view on screen still presents at the monitor's rate
(Chromium drives those frames), which makes the island's own motion look
worse next to it.

Qt picks the basic loop on the NVIDIA proprietary driver under a desktop
session: `qsgrenderloop.cpp` takes threaded on OpenGL only when the
platform reports `ThreadedOpenGL`, and qtwayland's
`QWaylandEglClientBufferIntegration` turns that off when `EGL_VENDOR` is
`NVIDIA` and `XDG_CURRENT_DESKTOP` is set (QTBUG-95817, resize freezes in
old drivers). The sandbox renders on Mesa, so it never showed this.
`shell.qml` sets `QSG_RENDER_LOOP=threaded`, which overrides that choice
for Qt Quick only (`QT_OPENGL_NO_SANITY_CHECK` would also work but drops
qtwayland's whole vendor list). Quickshell starts child processes with the
environment from before the pragmas, so apps launched from the island do
not inherit it.

Measured on the desk (Qt 6.11.2, NVIDIA 615.71.09, DP-4 at 240 Hz), with a
probe counting animation ticks and swapped frames per second:

|Variant|Loop|Animations|Frames|
|---|---|---|---|
|default, or only `QSG_USE_SIMPLE_ANIMATION_DRIVER`|basic|62|62|
|default with a web view on screen|basic|63|240|
|`QSG_RENDER_LOOP=threaded` (with the simple driver, 1 to 3 windows)|threaded|240|240|
|the same with a live WebEngineView (shared GL context, 2 windows)|threaded|340 to 380|240|
|the same, window resized about 110 times a second|threaded|215|190 to 230, no freeze|
|`QSG_RHI_BACKEND=vulkan`|threaded|60|60|

Idle CPU stays at zero on the threaded loop: it draws only while
something animates. Interactive resizes of an xdg toplevel (the web apps'
call windows, `AppPopup`) were not measured on NVIDIA; the layer surface
resize above is the closest test.

## Web views across windows

The threaded loop gives every window its own render thread and OpenGL
context. Each web app has one view, which `WebApp.attach` reparents into
the island of whichever monitor opens it. The view's texture keeps the
context it was made in for its clean-up, and after a move the new
window's render thread freed it (`NativeSkiaOutputDevice::swapFrame`,
called from `updatePaintNode` during sync) by making the old window's
context current: Qt aborts with `Cannot make QOpenGLContext current in a
different thread`. Upstream only hands that clean-up to the old window
from `releaseResources()`, a render job that races the new window's
first sync, so the crash was intermittent: ten in eleven days on the
desk, each freezing the island for up to a minute while the core was
dumped. `Compositor returned null texture` in the log marks those moves.

`qtwebengine-texture-cleanup.patch` wraps each texture's clean-up in
`native_skia_output_device_opengl.cpp`: called on its context's thread it
runs as before, called off it it is scheduled as a render job of the
window that made the texture, whose render thread owns that context.
The basic loop runs everything on the GUI thread and never takes the
new path.

The sandbox reproduces it on Mesa: open Slack, then move it between the
islands as fast as IPC allows, focusing each monitor and opening it there
every 20 ms. The unpatched stack aborted in all four runs, three of them
within ten rounds; with the patch, 1200 rounds passed with the view still drawing
and no growth in Quickshell's memory (`ISLA_SANDBOX_QUICKSHELL` set to
this checkout's `quickshell-webengine`):

```bash
for i in $(seq 300); do for m in DP-2 DP-4; do
  $S hyprctl dispatch focusmonitor $m >/dev/null
  $S qs ipc call isla openSlack; sleep 0.02
done; done
grep -c 'Cannot make QOpenGLContext current' $DIR/quickshell.log
```

## The animation driver

With one window per monitor, Qt's threaded loop drives animations from a
single timer at the primary screen's refresh rate, read once at startup.
`shell.qml` sets `QSG_USE_SIMPLE_ANIMATION_DRIVER=1`, so each window
advances animations on wall time in its own frame and every monitor
animates at its own rate (`docs/sandbox.md` has the rate lines). The
driver only exists on the threaded loop; on the basic one the variable
does nothing.

Every window still advances the same clock, so every running animation
ticks on every monitor's frames: with the desk's 155 and 240 Hz, about
395 times a second. For most animations that only costs a little extra
math, but the springs that size the island (`PillMotion`, the deck's
`pos` and `awake`, each glance page) relayout it on every step, and each
relayout walks the item tree (about 3600 items per island). They take
their window (`Spring.window`) and step once per frame of it, on its
`afterAnimating`, with the clock time summed since its last frame: the
same curve, at the rate the monitor draws. In the sandbox at the desk's
rates this took the GUI thread from 24.5% to 19% busy over an app's
open and close.

Any animation on that clock also makes every exposed window render each
of its frames, whether anything in it changed or not. The simple driver
is not tied to vsync (`QSGElapsedTimerAnimationDriver::isVSyncDependent()`
is false, `qsgcontext.cpp`), so the threaded loop
(`qsgthreadedrenderloop.cpp`) runs no shared animation timer: each
window's `polishAndSync` advances the driver and then calls
`window->requestUpdate()` on itself for as long as the driver runs, and
`animationStarted()` posts an update to every window. Qt says so in
`polishAndSync`: "one can end up in a situation where a non-animating
window gets updates continuously because there is an animation running
in some other window". That holds for anything on Qt's animation timer,
a QML animation or a C++ `QAbstractAnimation` alike (our springs, Spotify's
`PlaybackClock`): in the sandbox, `PlaybackClock` running alone, shown
nowhere, kept both islands at 158 and 245 fps and both wallpapers
drawing. A `Timer` or `QTimer` wakes no window (the idle shell runs
several and draws nothing).

The driver stays all the same, in `shell.qml` and `lock.qml` (the
sandbox gets it from those pragmas; nothing else sets it). The default
driver, with more than one window exposed, falls back to one timer at
the primary screen's rate read at startup, 6 ms with a 155 Hz primary:
a 240 Hz monitor would show each step for one or two frames (judder),
and a shell started before the monitors reach their mode would animate
at 60 fps for good. The simple driver keeps every monitor at its own
rate; its cost is the above, and the lock pays it too (one surface per
screen, all drawing while any of its motions runs).

So a motion that loops for long (the meeting's breath, a bubble's alert,
Join's halo, the in-call dot, the ringing bell and answer button, the
speakers' halos, the skeletons, edit mode's jiggle, the agents' star,
the waveform, Spotify's equalizer) never runs on Qt's animation timer:
`Isla.Wave` (`packages/isla-native/wave`) steps it on its own window's
frames only. `WindowClock` runs its clients on that window's
`afterAnimating` (emitted on every `polishAndSync`) and asks that window
alone for the next frame; `Cycle`, through `shell/ui/wave/WaveLoop.qml`,
is a looping keyframe track (keys, durations, easings, as a
SequentialAnimation of NumberAnimations), and `Oscillator` writes a sine
product (the star's rays, the waveform's bars). Both write the property
straight from C++. In the sandbox at a meeting's start (the waiting room
breathing on DP-2, 155 and 240 Hz, wallpapers on), DP-4's island went
from 242 frames a second to none and both wallpaper threads went idle:
the render threads' CPU fell from 4.29 and 3.02 s to 1.47 and 1.17 s
over 30 s (two rounds each, against main).

A motion slower than the window uses `WindowClock::wake()` instead: the
client runs once on a precise timer between frames, and its write dirties
the item, which asks that window alone for one frame. A shader wallpaper
(`ShaderClock`, `docs/wallpaper/README.md`) steps so at 24 to 60 fps on a
155 or 240 Hz monitor with nothing asked between steps; a write on
`afterAnimating` instead would dirty the item inside the frame and ask for
a second, empty one per step.

The overlays outside the island (the workspace overview, the window
switcher, the polkit dialog) and the scrim under them step on their own
window too. `OverlayMotion`'s springs are `FrameSpring`s (NativeSpring's
closed form, settle test and step cap on a `WindowClock`, through
`shell/ui/wave/WaveSpring.qml`), and the scrim's fade, the overview
tiles' crossfade and its cells' hover ring are `FrameTween`s (a
Behavior's NumberAnimation, through `WaveTween.qml`). Opening the
overview in the sandbox kept both islands and both wallpapers drawing
through its open, about 160 frames a second each on the 240 Hz monitor
and 42 on the 60 Hz one; now they draw none. Without Isla.Wave both fall
back to Spring and NumberAnimation.

The island's own springs (the deck's page position and Home's wake, the
pill's size, each glance page's size, the workspace strip's lens) are
`FrameSpring`s too, made by `Waves.windowSpring`: a workspace switch
flashes the strip on that island and wakes no other window. In the
sandbox it drew about 260 frames on each wallpaper and 65 on the other
island before; now none, and only the switching island draws.

What still runs on Qt's timer, and so still wakes every window while it
runs: the island's other Behaviors (a motion's length), the theme crossfade,
a temporary glance's draining ring (its dwell, 3 to 5 s), and these,
which can run for minutes:

|What|While|Bounded by|
|---|---|---|
|Spotify's `Isla.Playback` clock and break dots|a Spotify view or card is on screen and playing|the view; kept open (Keep open) it runs for as long as music plays|
|the NixOS switch's indeterminate `LoadingBar`|a switch runs and has no build counts yet, its card on screen|the switch's evaluation, minutes|
|the calendar accounts panel's spinner (`PanelFooter`)|the island waits for an account to be added in Online Accounts and the panel is on screen|the user|
|the VPN shield's pulse|`Vpn.busy` (connecting or disconnecting), the glyph on screen|the `nordvpn` command answering (polled every second meanwhile)|
|loading spinners and skeleton sweeps (Spotify, the file picker, the calendar, the system tiles)|their item is on screen and loading|the request; a stuck request shows its spinner for as long as it hangs|

None is unbounded by design; the Spotify clock is the one that runs for
long in daily use. Moved onto `WindowClock` (tried, not merged), with the
player on DP-2 it left both islands at full rate (DP-4's pill shows the
playing waveform) and only the wallpapers went idle: their render threads
from 0.50 to 0.63 s per 20 s down to 0.11 and 0.12, while the islands'
rose about as much (render total 1.90 to 2.32 s on main, 2.32 to 2.78 on
the try; three alternating rounds).

Every looping motion runs only while its item is visible (a page off
the pager, a hidden bubble or row stops it); like before, it starts over
from its first frame when it shows again, which is how it looks whenever
its state begins.

No script runs per frame. A looping pulse animates the drawn properties
themselves (a halo's `anchors.margins`, `border.width` and `opacity`)
with the easing the old phase had, never a `phase` property read by
bindings: each binding would run on every tick. A glow and its ring
(the meeting's breath, a bubble's alert) are drawn once at each end, the
shadows `cached`, and only their opacities animate: nothing about a
shadow or its geometry changes per frame.
A count that ends something (a temporary glance's dwell, an ear's hold)
is a Timer settled when the count pauses, and its ring drains with its
own NumberAnimation. A check that ends a motion reads the springs'
`moving` changes, or a binding that reads values only while that motion
runs (`sinking && ...`).

The springs themselves run in C++: `shell/ui/Spring.qml` is a thin
`NativeSpring` (`packages/isla-motion`, QML module `Isla.Motion`) that
only binds Theme.reducedMotion, so no JavaScript runs per tick or per
frame. It keeps the QML spring's math and timing exactly: the same closed
form, settle test and 1/30 s cap, and the same clock as FrameAnimation's
(a `QAbstractAnimation` that never ends, ticked by `QUnifiedTimer` like
every QML animation, timed by the wall clock between ticks). It uses
public Qt API only. The wrapper (`quickshell-webengine`) finds the module
through its QML import path; qmllint reads a build on the consumer's Qt.

Spotify's position and lyrics follow the same rule: `Isla.Playback`
(`packages/isla-native/playback`) steps the interpolated position on the
same animation clock, matches it against the lyric lines, and sets the
geometry of what moves with it itself: the position bars anchor their
fill and knob to a `ProgressEdge`, the sung words are `LyricFill` clips,
a break's dots are `BreakDot`s. QML binds only to values that change on
a line switch or once a second; `tools/perf/binding-rate.sh` counts what
still runs (docs/sandbox.md, "Spotify's playback and lyrics").

## Empty texts and the viewport

Whenever an item moves or resizes, Qt Quick tells its subtree
(`QQuickItemPrivate::transformChanged`) as long as some descendant has
the `ItemObservesViewport` flag, and every flagged `Text` also rebuilds
its paint node. Only a `Text` over 10000 characters needs the flag (it
culls lines outside the viewport), and `QQuickText::setText` sets it for
those. But `QQuickTextPrivate::init` also set it on every new `Text`
"until size is known", and only a layout cleared it: an empty `Text` in a
hidden view, never laid out, kept it for good. The island had 85 of them,
so every frame of a morph walked all ~3600 items of each island.
`qtdeclarative-text-viewport.patch` drops that default. Nothing visible
changes; in the sandbox, with only `libQt6Quick` swapped
(`LD_LIBRARY_PATH`), the GUI thread's instructions over an app's open and
close fell from 1385M and 1633M to 720M and 524M (two runs each,
`tools/perf/open-budget.sh`). Patching qtdeclarative rebuilds everything
that depends on it in the scope, QtWebEngine included.

## The startup check

Every island logs its rates once, a few seconds after it appears (at
start and when a monitor is turned on), from `pill/island/FrameRateCheck.qml`:

```
$ journalctl --user -u quickshell | grep 'isla: DP'
isla: DP-4 240 Hz, animations 240 fps, frames 240 fps
```

Animations count ticks of Qt's animation clock, which all islands share
(with two monitors it reads about the sum of both rates); frames count
that island's own swaps. A warning (`slower than the monitor`) means one
of them is under 90% of the monitor's rate: the basic loop logs
`animations 62 fps, frames 0 fps`. To see the loop Qt chose, run
Quickshell with `QSG_INFO=1` (`threaded render loop` or
`basic render loop`).

## Drags over the web views

QtWebEngine answers a drag move over a web view only once the page's
renderer has: `QQuickWebEngineView::dragMoveEvent` calls
`WebContentsAdapter::updateDragPosition`, which sends `DragTargetDragOver`
and then spins Chromium's tasks on the GUI thread until the renderer's
`UpdateDragOperation` comes back, for at most 3 s
(`waitForUpdateDragActionCalled` in `src/core/web_contents_adapter.cpp`,
which logs `updateDragAction was not called within 3000 ms`). On Wayland
every pointer motion of a drag reaches the app as its own synchronous
move (`QWaylandDataDevice::data_device_motion`), so a page whose renderer
is busy or hung during a drag (a link, an image, text or a file dragged
over WhatsApp or Slack) stalled the whole shell 3 s per motion, with no
other event handled in between. The render loop plays no part: the
sandbox reproduces it on Mesa with a page that blocks in `dragover`.

Quickshell's patch (`packages/quickshell-webengine`) adds an application
event filter, the drag guard: it times each move a web view handles, and
a view that took 250 ms or more gets no more moves (nothing over it
accepts the drag) until the drag leaves it, enters it again or drops on
it, where the drop becomes a leave. A hung page now costs one stall of at
most 3 s per entry, logged as `quickshell.webdrag: A web page took ... ms
to answer a drag`; a healthy page answers in a few milliseconds and drags
in, out of and within it work as before. Taking the 3 s out entirely needs
a QtWebEngine patch, which means a Chromium build.

## Known Qt bugs

**A plain `.js` `WorkerScript` source loses its top-level `let` and
`const` (Qt 6.11.2, unpatched).** `WorkerScript::ready`
(`src/qmlworkerscript/qquickworkerscript.cpp:373`) runs a non-module
worker's root function directly in `engine->rootContext()`, the 32-byte
global context. The type loader compiled that file as a script imported
by QML (`src/qml/qml/qqmlscriptblob.cpp:88`), whose top-level lexical
declarations are locals of a scope the caller provides: the QML import
path makes one (`QQmlScriptData::scriptValueForContext` calls
`ExecutableCompilationUnit::instantiate()`, `qqmlscriptdata.cpp:85`, and
`Heap::Module::init` sizes its `CallContext` by `nLocals`,
`jsruntime/qv4module.cpp:32-38`), the worker does not. So the first
`let` is read and written 16 bytes into the next heap object and is never
marked. The emoji worker's `let list` shared the text pointer of a
`"done"` string (one is allocated per iterator step,
`jsruntime/qv4iterator.cpp:26`) and crashed in
`Lookup::getterProto` reading `list.slice`. The emoji search is native
now (`Isla.Emoji`), so Isla has no worker scripts left; a new one must be
an ES module (`.mjs`), which `WorkerScript::ready` instantiates as a
module with a scope of its own, whatever its top level declares.

**A computed optional call, `obj[key]?.(arg)`, calls the wrong thing
(Qt 6.11.2).** In `Codegen::visit(CallExpression)` the computed key's
function is loaded into `base.element`, which shares a union with
`elementSubscript` (`qv4codegen_p.h`); the optional null check then
reloads through `elementSubscript`, the wrong register: on a table in a
`property var` the call silently does not happen, on a local object
Quickshell segfaults. Plain member calls (`obj.f?.()`) are fine. Don't use
computed optional calls in QML's JavaScript: read the function into a
local and test it (`const take = parts[id]; if (take) take(part);`, as
CoreProcess does).

**The garbage collector's steps default to 5 ms.** V4 collects in
incremental steps of `QV4_GC_TIMELIMIT` ms, `(1000 / 60) / 3` by
default (`memory/qv4mm.cpp`), sized for 60 Hz and longer than a 240 Hz
frame (4.2 ms). The service sets it to 2 (`modules/home.nix`): while
Files read a 10,000-entry folder in parts, the collector's steps were the
longest stalls left, about 5 ms each; at 2 ms the longest of its parsing
turns dropped to about 3 ms, and the longest stall going to that folder from about
50 ms on main to 6 to 12 ms (`tools/perf/files-stall.sh`).

**An item reparented into its window by a binding keeps that window
after it goes (Qt 6.11.2, Quickshell 0.3.1).** With
`parent: x.QsWindow.contentItem` inside a PanelWindow, the binding runs
while Qt's `QQuickItemPrivate::refWindow()` is still handing the new
window down the content item's `childItems` (the attached `QsWindow`
signals `windowChanged` from inside it). `setParentItem` appends the item
to that list, the loop reaches it, and it is counted twice
(`windowRefCount` 2). When the monitor goes, Quickshell's
`deleteWindow(false)` drops the content item's window, which takes one
count away, and the `QQuickWindow` is freed. The item still points at
it, and its destructor's `derefWindow()` segfaults when Variants deletes
the delegate. So never bind `parent` to `QsWindow.contentItem` or
`QsWindow.window`: declare the item as a child of the PanelWindow
itself, as IslaWindow does Annotate's `IslandBlank`. The PR that closed
#61 has a 30-line repro on stock Quickshell.

**A component from `Qt.createComponent` with no parent can be deleted
while a property still holds it.** It belongs to JavaScript, and V4's
collector deletes a parentless JavaScript-owned object once no script
value references it. A QML property holding it does not count, and
reads null afterwards without notifying (so `ok` bindings on it stay
true). VideoKit's `video` went this way once a shader and then a video
were picked, and the next video layer (a monitor plugged in again) found
no component. Pass the singleton as the third argument
(`Qt.createComponent(url, Component.PreferSynchronous, root)`), as
ShaderKit and VideoKit do: an object with a parent is never collected.

## The pin

Patching QtWebEngine means building Chromium: 1h40 on 12 cores of the
desktop (6.11.2), longer on a busier host. So the whole Qt stack comes
from its own input, `nixpkgs-isla`, pinned to a fixed nixpkgs revision in
`flake.nix` and not following the consumer's `nixpkgs`. A
`nix flake update` in host-config never moves it.
`packages.quickshell-webengine`, `packages.qtwebengine`,
`packages.isla-motion` and `packages.web-dictionaries` use it, and the
Home Manager module takes them from this flake
(`lib.modules.importApply`), never from the consumer's pkgs.

Pinned now: `c59305bab2065cfecc4944690d9eedbb56f3a9fa` (QtWebEngine 6.11.2).

## The binary cache

The built closure (patched QtWebEngine, Quickshell, the dictionaries)
lives in `isla-cache`, a private Cloudflare R2 bucket on the personal
account. The personal layer of host-config (`nixos/isla-cache.nix` in
host-config) lists it as a substituter and hands the nix-daemon a
read-only token through sops.

```
substituter  s3://isla-cache?endpoint=c4c6b9a48d0af8cbf5b00546b388b78c.r2.cloudflarestorage.com&region=auto&profile=isla-cache
public key   isla-cache-1:x8tKEMJ+tyYguvO1cp0aGk8xVKeakbuJvTBXegSnqz0=
```

On the build host, never committed: the signing key
`~/.config/nix/isla-cache.key`, and the write token as an AWS credentials
file with an `isla-cache` profile, `~/.config/nix/isla-cache-r2-write`.
Both tokens are bucket-scoped R2 tokens; the read one cannot write. The
bucket holds only Qt and Quickshell binaries, no Isla code. It used to be
a release of the host-config repo, which stopped serving when that repo went
private: release downloads of a private repo answer 404 to any token.

The cache holds the runtime outputs, not the `-dev` ones. Anything that
compiles against the patched scope needs those, so changing
`quickshell-webengine` or `isla-motion` rebuilds QtWebEngine (Chromium)
unless the host still has them. `isla-native` (Isla's other C++ QML
modules, one directory each: `Isla.Graph`, the System glance's graphs)
builds on the pin's stock Qt from cache.nixos.org instead and reaches the
shell through `QML_IMPORT_PATH` (modules/home.nix): it links only public
Qt Quick API, and at runtime its `libQt6Quick.so.6` is the patched one the
shell has already loaded under that soname.

## Bumping

1. Set the new revision in `flake.nix` (`nixpkgs-isla.url`), usually the
   one host-config locks for `nixpkgs`, and `nix flake lock`.
2. Check the patches still apply: `nix build .#qtwebengine.src`, unpack
   `src/core/render_widget_host_view_qt.cpp` and
   `src/core/compositor/native_skia_output_device_opengl.cpp`,
   `patch -p1 --dry-run` each; the same for `src/quick/items/qquicktext.cpp`
   from `nixpkgs-isla`'s `qt6.qtdeclarative.src`. Adapt a hunk if its file
   moved.
3. Build detached, on at most the cores the host can spare:

   ```bash
   setsid -f nix build .#quickshell-webengine .#web-dictionaries .#qtwebengine \
     --cores 12 --max-jobs 1 -L --keep-going \
     --out-link ~/.cache/isla-build/qtwebengine-vsync >/tmp/qt-build.log 2>&1
   ```

   The out-link is the GC root that keeps hours of work through a
   garbage collection.
4. Test frame pacing in the sandbox (`docs/sandbox.md`, the refresh rate
   lines and `ISLA_SANDBOX_QUICKSHELL`).
5. Refill the cache with the paths cache.nixos.org does not have. A
   binary cache only accepts a path whose references it holds, so copy
   the whole closure to a local file cache and upload just those paths:

   ```bash
   key=~/.config/nix/isla-cache.key
   export AWS_SHARED_CREDENTIALS_FILE=~/.config/nix/isla-cache-r2-write AWS_PROFILE=isla-cache
   endpoint=https://c4c6b9a48d0af8cbf5b00546b388b78c.r2.cloudflarestorage.com
   new=$(nix path-info -r ~/.cache/isla-build/qtwebengine-vsync* | sort -u |
     while read -r p; do
       nix path-info --store https://cache.nixos.org "$p" >/dev/null 2>&1 || echo "$p"
     done)
   rm -rf /tmp/isla-cache-full /tmp/isla-cache && mkdir -p /tmp/isla-cache/nar
   nix copy --to "file:///tmp/isla-cache-full?compression=zstd&secret-key=$key" $new
   cd /tmp/isla-cache-full
   printf 'StoreDir: /nix/store\nPriority: 60\n' >/tmp/isla-cache/nix-cache-info
   for p in $new; do
     h=$(basename "$p" | cut -d- -f1)
     cp "$(sed -n 's/^URL: //p' "$h.narinfo")" /tmp/isla-cache/nar/
     cp "$h.narinfo" /tmp/isla-cache/
   done
   aws s3 cp --recursive --endpoint-url "$endpoint" --region auto /tmp/isla-cache s3://isla-cache/
   nix path-info --store "s3://isla-cache?endpoint=${endpoint#https://}&region=auto&profile=isla-cache" $new
   ```

   Old objects can stay: R2 is free up to 10 GB, and one Qt closure is
   about 180 MB.
