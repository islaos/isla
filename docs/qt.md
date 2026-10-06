# Isla's Qt stack

The island's web views (WhatsApp, Slack) run on QtWebEngine inside
Quickshell. Upstream QtWebEngine never tells Chromium's compositor the
screen's refresh rate, so every view ran at 60 fps on any monitor.
`packages/qtwebengine-vsync` patches it (one call in
`RenderWidgetHostViewQt::updateScreenInfo`, see the patch's header) and
returns the Qt 6 scope with that QtWebEngine; Quickshell, the dictionary
converter and everything else that loads QtWebEngine build against it.

The island itself (plain Qt Quick) had the same symptom for another
reason: with one window per monitor, Qt's threaded render loop drives
animations from a single timer at the primary screen's refresh rate, read
once at startup. `shell.qml` sets `QSG_USE_SIMPLE_ANIMATION_DRIVER=1`, so
each window advances animations on wall time in its own frame and every
monitor animates at its own rate (`docs/sandbox.md` has the rate lines).

## The pin

Patching QtWebEngine means building Chromium: 1h40 on 12 cores of the
desktop (6.11.2), longer on a busier host. So the whole Qt stack comes
from its own input, `nixpkgs-isla`, pinned to a fixed nixpkgs revision in
`flake.nix` and not following the consumer's `nixpkgs`. A
`nix flake update` in host-config never moves it.
`packages.quickshell-webengine`, `packages.qtwebengine` and
`packages.web-dictionaries` use it, and the Home Manager module takes them
from this flake (`lib.modules.importApply`), never from the consumer's pkgs.

Pinned now: `c59305bab2065cfecc4944690d9eedbb56f3a9fa` (QtWebEngine 6.11.2).

## The binary cache

The built closure (patched QtWebEngine, Quickshell, the dictionaries)
lives in a file binary cache served from the assets of the `isla-cache`
release of the public host-config repo; host-config lists it as a substituter.

```
substituter  https://github.com/alysnnix/host-config/releases/download/isla-cache
public key   isla-cache-1:x8tKEMJ+tyYguvO1cp0aGk8xVKeakbuJvTBXegSnqz0=
```

The signing key is `~/.config/nix/isla-cache.key` on the build host
(never committed). The release holds only Qt and Quickshell binaries,
no Isla code.

## Bumping

1. Set the new revision in `flake.nix` (`nixpkgs-isla.url`), usually the
   one host-config locks for `nixpkgs`, and `nix flake lock`.
2. Check the patch still applies: `nix build .#qtwebengine.src`, unpack
   `src/core/render_widget_host_view_qt.cpp`, `patch -p1 --dry-run`.
   Adapt the hunk if the file moved.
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
5. Refill the cache with the paths cache.nixos.org does not have. A file
   cache only accepts a path whose references it holds, so copy the whole
   closure and keep just those paths, flattened (release assets have no
   directories, so `URL: nar/x` becomes `URL: x`):

   ```bash
   key=~/.config/nix/isla-cache.key
   new=$(nix path-info -r ~/.cache/isla-build/qtwebengine-vsync* | sort -u |
     while read -r p; do
       nix path-info --store https://cache.nixos.org "$p" >/dev/null 2>&1 || echo "$p"
     done)
   rm -rf /tmp/isla-cache-full /tmp/isla-cache && mkdir /tmp/isla-cache
   nix copy --to "file:///tmp/isla-cache-full?compression=zstd&secret-key=$key" $new
   cd /tmp/isla-cache-full
   printf 'StoreDir: /nix/store\nPriority: 60\n' >/tmp/isla-cache/nix-cache-info
   for p in $new; do
     h=$(basename "$p" | cut -d- -f1)
     cp "$(sed -n 's/^URL: //p' "$h.narinfo")" /tmp/isla-cache/
     sed 's|^URL: nar/|URL: |' "$h.narinfo" >"/tmp/isla-cache/$h.narinfo"
   done
   gh release upload isla-cache --repo alysnnix/host-config --clobber /tmp/isla-cache/*
   nix path-info --store https://github.com/alysnnix/host-config/releases/download/isla-cache $new
   ```

   Old assets can stay; they cost nothing but space. Do not open
   `/tmp/isla-cache` as a store (`--store file://...`) before uploading:
   that creates `nar/`, `log/` and `realisations/` directories in it.
