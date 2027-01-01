# isla-system

The Rust process for system services: Bluetooth pairing, polkit, sampling, Tailscale, Logitech devices and more.

The shell starts one and keeps it running ([`IslaSystem.qml`](../../shell/services/core/IslaSystem.qml)). It reads one JSON request per line and writes replies and events. `src/areas.rs` offers each request to the areas in turn. The sampler, Tailscale and the Workshop watch only while the island asks; Logitech devices are also watched when a setting of theirs is remembered. Logs never carry a code, a PIN or a password, and each request line is wiped from memory after use.

Inside an `isla-sandbox` it never touches the machine's system bus, services or Steam. A new area that reaches the host needs the same fence (`src/sandbox/`).

- Requests, events and each area's rules: [`PROTOCOL.md`](PROTOCOL.md)

<!-- pages:start -->

## Modules

- [`src/peripherals/`](src/peripherals/README.md): Logitech mice (HID++ 2.0), Centurion headsets and Keychron keyboards on `/dev/hidraw*`.
- [`src/polkit/`](src/polkit/README.md): The polkit authentication agent, whose password dialog the island draws.
- [`src/sampler/`](src/sampler/README.md): The numbers of the System glance: CPU, memory, disks, network, GPU and top processes.
- [`src/workshop/`](src/workshop/README.md): Wallpaper Engine's Steam Workshop: searches, previews and the items Steam downloaded.

## Small folders

- `src/audio/`: The Sound page's sound cards: runs pw-dump off the island's GUI thread and answers only the cards and the running rate.
- `src/bluez/`: BlueZ on the system bus: the pairing agent (`org.bluez.Agent1`) whose requests the island answers, and the island's pair and cancel calls, made from this connection so BlueZ asks this agent.
- `src/camera/`: Apps holding a camera open themselves (V4L2, as Chrome does without the camera portal), which PipeWire never sees: inotify on the video device nodes wakes one thread on each open and close, and only then is `/proc` scanned for the holders.
- `src/games/`: Settings > Games: one frame rate limit for every Steam game, per game exceptions and MangoHud's in-game overlay, written as MangoHud's config files; the games Steam installed; the games running now.
- `src/login/`: logind's session actions on the system bus: suspend, power off, reboot, and logout of the user's display session.
- `src/monitors/`: Settings > Display: each monitor's own controls over DDC/CI (`/dev/i2c-N`); only the buses of connected screens, and a fake monitor inside a sandbox.
- `src/power/`: power-profiles-daemon holds on the system bus, kept on one connection for the life of the process: the daemon drops a hold when its holder leaves the bus, so the island's holds end with it.
- `src/sandbox/`: The sandbox fence: inside an isla-sandbox the helper touches only the sandbox's own system bus and sockets and watches only its own paths, never the machine's.
- `src/switch/`: The NixOS switch listener: the `switch` script and nix's json log write to a Unix socket, readers update one run, and one emitter thread sends `switch` events at most every 250 ms.
- `src/tailscale/`: Tailscale through tailscaled's LocalAPI on its Unix socket: the probe, the watch that sends `tailscale` events, and the two prefs the island sets.
- `src/wallhaven/`: Wallhaven: searches through its API, thumbnails into a cache, full wallpapers into a folder, and the API key in the keyring, all through curl.
- `src/web/`: What the web areas (Wallhaven, the Workshop) share: the curl runner, the id map, the keyring, the thumbnail queue and cache, the query encoding.

## Files

- `default.nix`: isla-system: the Rust system helper of the Isla island shell (shell/services/core/IslaSystem.qml).
- `src/areas.rs`: The areas the helper serves and the routing of a request to the one that answers it.
- `src/gamemode.rs`: GameMode's clients on the session bus: who gamemoded is optimising, announced at start and after every change.
- `src/locked.rs`: The display session's lock as logind keeps it: its `LockedHint`, which the lock screen (isla-lock) sets once the compositor confirmed every screen covered, becomes the `locked` event, once at start and on every change.
- `src/main.rs`: isla-system: the system helper of the Isla island shell.
- `src/proto.rs`: The wire: one JSON object per line on stdout, shared by every thread.
- `src/sleep.rs`: logind's sleep on the system bus: `PrepareForSleep(false)`, the machine woke up, becomes the `resumed` event, so services that wait on wall clock deadlines (Keep awake, night light) check them at once.

<!-- pages:end -->
