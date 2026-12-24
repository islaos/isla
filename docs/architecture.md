# Architecture

Isla is one Quickshell (QML) process that draws the whole desktop shell, plus
helper processes for what QML should not do, C++ modules for what runs every
frame, and Nix modules that install it all. The full path by path map is the
tree of module pages that starts at [`INDEX.md`](../INDEX.md).

```
Nix modules (modules/) -> user units, packages, Hyprland binds, environment
  quickshell.service: shell/shell.qml
    pill/    one island per monitor  <- glances/, apps/, control/, ...
    services/ singletons             <-> helper processes (stdio JSON lines)
    C++ modules: Isla.Motion, Isla.* <- ui/, glances/, annotate/, ...
  isla-lock.service: shell/lock.qml    isla-idle.service (Rust)
```

## The island (pill)

`shell/shell.qml` creates an `IslaWindow` per monitor. The layer surface is a
fixed transparent canvas and the pill morphs inside it. Every view the island
can show is an `Activity` in its `ActivityStage`: of those that are wanted,
the highest priority is on screen. `pill/deck/Deck.qml` is each monitor's
state machine (carousel, open view, idle return, bubbles, menu, edit), and
`services/island/Decks.qml` lets keys and IPC act on the focused monitor.

Keys reach the island as IPC: Hyprland binds (`modules/hyprland.lua`) call
`qs ipc call <target> <function>`, handled by `shell/IslaIpc.qml`,
`shell/ShellIpcs.qml` and the handlers beside each feature.

## Glances

A glance is a `GlanceDef` in `shell/glances/<kind>/`: a pill row
(`GlanceRow`), a bubble mini, a card (`GlanceCard`) and quick actions.
`glances/Glances.qml` lists them all, once for every monitor; each Deck builds
its carousel from that list, `available`, `liveRank` and the user's order.
See [adding a glance](development.md#adding-a-glance).

## Services

`shell/services/` holds the singletons that own state and talk to the system
(clock, audio, network, weather, theme, and so on). Views read services and
call them; a service never depends on a particular view. Most services either
use Quickshell's own integrations, run a command line tool, or talk to a
helper.

## Helper processes

`services/core/CoreProcess.qml` runs a long lived helper speaking JSON lines
over stdio, with request ids, events and limited restarts. Each helper has a
`PROTOCOL.md` in its package.

|Helper|Language|Used by|
|---|---|---|
|`isla-system` (BlueZ agent, polkit agent, sampler, session, Tailscale, Wallhaven, Workshop)|Rust|`services/core/IslaSystem.qml`, one for the session|
|`isla-files`|Rust|`apps/files/`|
|`isla-calendar`|Rust|`apps/calendar/`|
|`isla-mail`|Rust|`apps/mail/`|
|`isla-wallpaper-player` (decoder, in bubblewrap)|C++|the `Isla.Wallpaper` and `Isla.Viewer` modules|

`isla-idle` (Rust) is a systemd user service of its own, installed with the
lock. The lock screen (`shell/lock.qml`) is a separate Quickshell process in
`isla-lock.service`, so restarting or crashing the island never unlocks.

## Native modules

- `packages/isla-motion` (`Isla.Motion`): `NativeSpring`, behind
  `shell/ui/Spring.qml`. It is built with the patched Quickshell.
- `packages/isla-native`: the other C++ QML modules (graph, ink, wave,
  wallpaper, viewer and more), one directory each, found through
  `QML_IMPORT_PATH`. Most are loaded by URL, so a missing module costs only
  the feature that needs it. Its `default.nix` says why they live apart from
  the Quickshell build.

Quickshell itself is patched for QtWebEngine, which the web app views need
([Qt stack](qt.md)).

## Nix modules

|Module|What it does|
|---|---|
|`modules/home.nix` (`homeManagerModules.default`)|the `quickshell` user service and its environment (helper paths, `QML_IMPORT_PATH`, feature switches), desktop entries, portal, icons, Hyprland binds; imports `clipboard.nix`, `drive.nix` and `lock/`|
|`modules/nixos.nix` (`nixosModules.default`)|the system side: browser policy, DDC/CI, the lock's PAM service, the recorder's capture; `focus/` is Focus's root half|
|`modules/greeter/`|the login screen on greetd (`shell/greeter.qml`), used by islaOS|
|`modules/islaos/`|islaOS: the live ISO, the VM, the installer and the installed system ([islaOS](islaos/islaos.md))|

Arch Linux has its own packaging of the same shell in `distro/arch/`
([guide](distro/arch.md)).
