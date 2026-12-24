# Sandbox fakes

The fake services of `isla-sandbox`, so that a test never reaches the real machine or a real account.

`system.sh` starts them with `--with-system-fakes`: a private system bus with python-dbusmock services, and stand-ins for web APIs on Unix sockets. A running sandbox changes their state with `isla-sandbox fake AREA ...`. Stand-ins for command line tools live in [`tools`](../../tools/README.md).

- What each fake answers: [`docs/sandbox.md`](../../docs/sandbox.md#system-fakes)

<!-- pages:start -->

## Small folders

- `cmd/`: The `isla-sandbox fake` command, which sends each area to its fake.
- `fakectl/`: `fake.py`'s commands for the network, Bluetooth, power, the session, polkit and GameMode.
- `polkit/`: A fake polkit service and a fake agent helper.
- `session/`: A fake GameMode on the session bus.
- `steam/`: A fake Steam: Web API, previews, library tree and games.
- `switch/`: Recorded Nix logs of switches, replayed by `switch.py`.
- `swrun/`: The password request and the build and activation steps of `switch_run.py`.
- `templates/`: python-dbusmock templates for NetworkManager, BlueZ, power profiles and logind.
- `tslib/`: The request handler and the made up tailnet of `tailscaled.py`.
- `whlib/`: The request handler, state and `ctl` of `wallhaven.py`.

## Files

- `audio.sh`: isla-sandbox audio: a private PipeWire, WirePlumber and pipewire-pulse in the sandbox's runtime dir, with null devices only, and `fake stream`, the app streams that play into them. sandbox and prog are globals of isla-sandbox.sh and common.sh.
- `fake.py`: Drives the sandbox's fake system services (Wi-Fi, Bluetooth, power profiles, logind, polkit, GameMode) on its private buses: `isla-sandbox fake AREA ...`.
- `inuse.sh`: isla-sandbox in-use fakes: an app recording the microphone, a camera read through PipeWire or held open as a stand-in device, and a screen share, for the in-use dots and the "In use" group. sandbox and prog are globals of isla-sandbox.sh and common.sh.
- `switch.py`: Replays a recorded NixOS switch into isla-system's switch socket for isla-sandbox: the start marker, nix's internal-json log, a pause for the activation, and the end marker.
- `switch_run.py`: The sandbox's stand-in for the user's switch command (ISLA_SWITCH_COMMAND): plain progress lines for about 20 s, the switch socket's markers and nix log, and the fake polkit's password request before a fake activation.
- `system.sh`: isla-sandbox system fakes: a private system bus with python-dbusmock services on it, and GameMode on the sandbox's session bus, so system settings tested in the sandbox never reach the real machine, and the fake-cmd.sh's `fake` command that drives them. sandbox, prog and lib_dir are globals of isla-sandbox.sh and common.sh.
- `tailscaled.py`: A fake tailscaled LocalAPI on a Unix socket for isla-sandbox: status, prefs, the IPN bus watch stream and prefs changes, plus `ctl` to move its state.
- `wallhaven.py`: A fake Wallhaven (API search, thumbnails, full images) on a Unix socket for isla-sandbox, with switchable download failures, plus `ctl` to switch them.
- `wallhaven_art.py`: The fake Wallhaven's made up catalogue (150 wallpapers, enough for a few pages) and its PNG images, drawn in pure Python, for sandbox/fakes/wallhaven.py.
- `wallhaven_search.py`: The fake Wallhaven's search: the catalogue filtered, sorted and paged as wallhaven.cc's API answers /api/v1/search.

<!-- pages:end -->
