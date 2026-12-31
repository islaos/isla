# Testing Isla in the sandbox

All Isla testing happens in `isla-sandbox`, never on the live session: do not
stop the `quickshell` service, move the real pointer, or `hyprctl reload` the
user's Hyprland. The sandbox is a headless Hyprland of its own with monitors
DP-2 (2560x1440 at 0,0) and DP-4 (1920x1080 at 2560,0), a private D-Bus
session and XDG dirs under `/tmp/isla-XXXXXX`. It runs the same Quickshell
binary and environment as the service, minus the service's NVIDIA pins
(`__EGL_VENDOR_LIBRARY_FILENAMES`, `VK_DRIVER_FILES`), with `-p <config dir>`.
The web views' spell checking dictionaries are the checkout's
(`QTWEBENGINE_DICTIONARIES_PATH`, from `packages/web-dictionaries`).

The shell's text comes from `Isla.I18n`, built from this checkout by
`nix run .#isla-sandbox`. The `isla-sandbox` on PATH brings the installed
texts, and `--env QML_IMPORT_PATH=...` replaces them: a text it does not know
shows as its key (`control.wifi.title`). After editing a text file, start again
with `nix run`.

`isla-sandbox` is on PATH wherever the Home Manager module is on. From a checkout of this
repo (or a worktree) that changes it: `nix run .#isla-sandbox -- <command>`.

```bash
isla-sandbox start <checkout>/shell     # prints export lines
S="isla-sandbox -s /tmp/isla-XXXXXX"   # or export ISLA_SANDBOX
$S shot DP-2 full.png                  # whole monitor
$S shot DP-2 "980,0 600x120" pill.png  # x,y relative to that monitor
$S move 1280 15                        # pointer, layout coordinates; hover follows
$S click; $S scroll 3; $S key Escape; $S type "fire"
$S click back; $S click forward        # mouse side buttons
$S hold ctrl; $S press; $S move 900 700; $S release; $S hold   # Ctrl+drag
$S keydown Escape; sleep 1.5; $S keyup Escape   # a held key: the client repeats it
$S drag 600 500 700 560 800 520        # left drag along points at 240 Hz (--hz N)
$S qs ipc call isla toggleLauncher
$S notify "Title" "Body"               # notify-send on the sandbox bus
$S restart                             # Quickshell again, after QML edits
$S run <cmd>                           # anything in the sandbox's namespace and env
$S stop                                # kills all it started, deletes the dir
```

`scroll` sends mouse wheel notches only. A touchpad's pixel stream goes
through the dev IPC (`ISLA_DEV=1`): `$S qs ipc call isladevinput wheel
DP-2 "30 30 30 30"` feeds those deltas to the pill's wheel, which settles
150 ms later as after a real stream.

Start options: `--with-logins` copies the WhatsApp, Slack, Discord and Telegram web profiles (never
YouTube Music's, whose saved YouTube session no test needs) and
the Spotify client id into the sandbox (copies, deleted on stop), so Spotify
shows its signed-out card; `--with-spotify-login` also copies the Spotify
token and sets `ISLA_SPOTIFY_NO_REFRESH=1`; `--devtools PORT` serves
QtWebEngine DevTools on 127.0.0.1:PORT; `--env K=V` adds environment, and
`ISLA_*` variables of the caller pass through. `--with-real-mail` lets
Mail's helper read real accounts ("Mail").
`--with-system-fakes`, `--with-audio` and `--slow-cpu` have their own
sections below.
Logs: `$DIR/quickshell.log`, `$DIR/r/hypr/*/hyprland.log`.

`ISLA_SANDBOX_QUICKSHELL=/abs/path/bin/quickshell` starts another Quickshell
than the service's, e.g. this checkout's `nix build .#quickshell-webengine`
when a change touches the Qt stack (`docs/qt.md`).

The monitors run at 60 Hz. To test frame pacing at the desk's rates, set
them on the sandbox's compositor (never the user's) and restart Quickshell
so the web views pick them up:

```bash
$S hyprctl keyword monitor DP-2,2560x1440@155,0x0,1
$S hyprctl keyword monitor DP-4,1920x1080@240,2560x0,1
$S restart
```

A few seconds after the restart each island logs its rates in
`$DIR/quickshell.log` (`isla: DP-2 155 Hz, animations ... fps, frames
156 fps`; see `docs/qt.md`, the startup check). The sandbox renders on
Mesa, where Qt already picks the threaded render loop; the desk's NVIDIA
driver did not, so a probe on the live session (a separate tiny
Quickshell, never the service) is the only test of that path.

Limits:

- It needs a DRM card with no monitor connected (here the Intel iGPU) for
  buffers. Override the card with `ISLA_SANDBOX_DRM_DEVICE`.
- No audio unless started `--with-audio`, no tray apps, no MPRIS players
  unless started with `run`. Volume and media views show their empty states.
- Without `--with-system-fakes` the sandbox has no system bus:
  `DBUS_SYSTEM_BUS_ADDRESS` and, in its namespace, the default socket path
  lead to a dead socket, so system-bus clients (Quickshell's Wi-Fi,
  Bluetooth, power profiles, UPower, and `isla-system`) find no bus: every
  system action is refused. `isla-system` also answers `offline` for
  session actions, power holds and BlueZ when it runs in a sandbox
  (`ISLA_SANDBOX_OWNED`) whose system bus is not the sandbox's own, a
  second fence behind the namespace.
- A copied WhatsApp session uses the same device identity as the live one.
  Keep its use short, and check that the live view is still signed in after.
- A copied Spotify token works until its access token expires (at most an
  hour), then the sandbox signs out. It must never refresh: Spotify rotates
  the refresh token on use and revokes the old one, which signs the live
  session out. `ISLA_SPOTIFY_NO_REFRESH=1` stops the refresh; never drop it
  while the token is a copy.
- Apps it opens (`xdg-open`, launcher entries) run in the sandbox, not on
  the real screens.
- The VPN glance drives `ISLA_NORDVPN`, which the sandbox points at the
  fake `nordvpn` CLI (`tools/vpn/fake-nordvpn.sh`, packaged in the
  sandbox's `fakes/`; an `ISLA_NORDVPN` of the caller wins): it keeps its
  state under `$XDG_RUNTIME_DIR/isla-fake-nordvpn` (`ISLA_FAKE_NORDVPN_DIR`),
  connects in 2 s, and starts logged out with
  `ISLA_FAKE_NORDVPN_LOGGED_OUT=1`. It also stands in for `ip`
  (`ISLA_NORDVPN_IP`): the VPN reads its status when the tunnel's link
  or a route through it changes, which the fake reports as `ip -o
  monitor link route` does. `set meshnet on` keeps the link up while the
  VPN is off (only the default route comes and goes, as with NordVPN's
  Meshnet), and `$S run $ISLA_NORDVPN drop` loses the tunnel behind the
  CLI's back. The real daemon's socket is not in the namespace, so the
  real CLI fails there.
- Brightness and the monitors' controls are two fakes over one directory,
  `$XDG_RUNTIME_DIR/isla-fake-ddcutil` (`ISLA_FAKE_DDCUTIL_DIR`); the
  monitors' `/dev/i2c-*` are not in the namespace. `ISLA_DDCUTIL` is the
  fake `ddcutil` (`tools/display/fake-ddcutil.sh`), which only detects:
  DP-2 on bus 4, DP-4 on bus 6. Reads and writes are `isla-system`'s fake
  AOC monitor, one per bus with every control (brightness 72% and 64%), so
  a checkout's helper must be running (`nix run .#isla-sandbox` builds no
  helper: pass `--env ISLA_SYSTEM_BIN=...`, see "System fakes"). The knobs
  are files there, read on every call, so a running sandbox can change them
  (or `ISLA_FAKE_DDCUTIL_*` at start): `displays` ("DP-2:4 DP-4:6"), `dead`
  (connectors that do not answer DDC/CI), `detect` and `delay` (seconds),
  `fail` (1: detect fails), `basic` (buses that answer only brightness and
  contrast) and `refuse` (control ids whose writes are dropped, so they
  fail). `calls.log` has one line per call start and end, and `OVERLAP`
  when a detect and a request shared a bus. Isla caches the detect in
  `$XDG_CACHE_HOME/isla/ddc.json` (the sandbox's own) and detects again
  when the cache lacks a screen or the screens change.
- Mail's helper runs in its fake mode (`ISLA_MAIL_FAKE=1`, `docs/mail/README.md`)
  unless the sandbox starts with `--with-real-mail`, so no test archives,
  marks or sends anything in a real mailbox.
- Night light runs `hyprsunset` against the sandbox's own compositor, so
  it never tints the desk; the service's PATH may lack it, so pass
  `ISLA_HYPRSUNSET=$(nix build --no-link --print-out-paths --inputs-from .
  nixpkgs#hyprsunset)/bin/hyprsunset`. `$S qs ipc call isla-night status`
  says the state, the warmth and the temperature on screen;
  `isladevclock set` moves the schedule's clock.

## The namespace

Everything the sandbox runs (its buses, the fakes, PipeWire, Hyprland,
Quickshell, the input helper, whatever they spawn, and every `$S run`, `$S
qs`, `$S hyprctl`) lives in an unprivileged user, mount, pid and IPC namespace
of its own (`sandbox/namespace/`). Its init is `tini`, which reaps
orphans; its host pid, start time and user namespace are in
`$DIR/namespace`, written once the mounts below are in place. Commands
enter it with `nsenter` after checking the holder is still that process,
and check from inside that they landed in that namespace.

Processes in it run as the user, with no capabilities and with
`no_new_privs` (`setpriv`), so neither a setuid bit nor a file capability
raises anything: `pkexec` and `sudo` give up (`pkexec must be setuid
root`) before they open any bus, and nothing inside can undo the mounts
(unmounting needs a capability; a nested namespace gets them locked).
Nested user namespaces still work, so the launcher's `bwrap` runs `qalc`.
The user's supplementary groups still count for permission checks
(docker, i2c, nordvpn, ...), which is why everything those groups open
is left out of the namespace's `/run` and `/dev`.

What the namespace has of its own:

- **`/run`**, a read only tmpfs with only the symlinks `current-system`,
  `booted-system`, `opengl-driver` and `opengl-driver-32`, `udev` and
  `systemd/resolve` bound read only (device enumeration, DNS through
  `/etc/resolv.conf`), and:
  - `/run/dbus`, whose `system_bus_socket` links to the fakes' bus
    (`$DIR/r/system_bus_socket`) or, without `--with-system-fakes`, to a
    dead socket (`$DIR/r/no_system_bus`), so a process that drops
    `DBUS_SYSTEM_BUS_ADDRESS` reaches the same bus, or none;
  - `/run/user/$UID`, the sandbox's runtime dir (`$DIR/r`): its session
    bus, its compositor's `wayland-*` and `hypr/`, its PipeWire with
    `--with-audio`, and no user manager. A live Hyprland signature,
    `WAYLAND_DISPLAY` or no variables at all reach the sandbox or nothing.

  Every other daemon's socket is absent: NordVPN, Docker, CUPS, the host's
  sshd, polkit's agent helper, systemd's varlink services, tailscale. So
  are the setuid wrappers of `/run/wrappers` (isla-sandbox resolves its
  tools past them, e.g. Hyprland's own binary).
- **`/dev`**, a read only tmpfs with only `dri`, `null`, `zero`, `full`,
  `random`, `urandom`, `tty`, a `pts` instance of its own (`ptmx`), a
  `shm` of its own and the `fd`, `stdin`, `stdout`, `stderr` links. No
  `i2c` (the monitors), `input`, `uinput`, `rfkill`, `snd`, `hidraw`,
  `video` or `fb`; the virtual pointer and keyboard are Wayland protocols.
- **`/proc`**, the pid namespace's own: the live session's processes are
  neither visible nor signalable (`pkill quickshell` inside sees only the
  sandbox's).
- **System V IPC and POSIX message queues**, the IPC namespace's own: no
  live session's shared memory, semaphores or queues (`ipcs` inside is
  empty).
- **`/sys/fs/cgroup`**, an empty read only tmpfs: the user manager
  delegates its cgroups to the user, and their `cgroup.kill` and
  `cgroup.freeze` would stop the live session's apps.
- **`/sys/fs/fuse/connections`**, an empty read only tmpfs: the user's
  FUSE connections' `abort` files would kill the live document portal and
  gvfs. With these two covered, nothing else in `/sys` is writable by the
  user.
- **`/tmp/.X11-unix`**, empty, so `DISPLAY=:0` finds no live Xwayland
  (the sandbox runs none).

Directories are covered rather than sockets: a restart of a live service
replaces its socket, which would take a bind on the old one with it, and
a directory also covers sockets made after the sandbox started.

Shared with the host: the network, loopback TCP included, which the web
views need. Anything listening there is reachable from inside: CUPS on
`127.0.0.1:631` (`lp` would print on real paper), the host's sshd on
`:22`, and the Postgres (`:5432`) and Redis (`:6379`) other agents use.
Also shared: `$HOME`, the rest of `/tmp` (the sandbox dir, other sandboxes'),
`/nix`, `/etc`, `/var` and the rest of `/sys` (read only to the user).
The host side (`stop`, the input FIFOs,
`tools/perf/*.sh`, a shell that sourced the export lines) works as before;
such a shell runs outside the namespace, so run what must see only the
sandbox through `$S run`.

## System fakes

`isla-sandbox start <checkout>/shell --with-system-fakes` gives the sandbox
a system bus of its own (`$DIR/r/system_bus_socket`, a `dbus-daemon` with
no service activation) and puts `DBUS_SYSTEM_BUS_ADDRESS` on it for
Quickshell, the compositor and everything `$S run` starts. libdbus, sd-bus,
GDBus, Qt D-Bus and zbus all take the bus from that variable, so `nmcli`,
`busctl --system`, `systemctl suspend` and Quickshell's own services reach
the fakes. In the sandbox's namespace the default socket path leads there
too ("The namespace"), so a process that drops the variable, or a setuid
program such as `pkexec`, never reaches the real bus.

On it, python-dbusmock serves (`sandbox/fakes/`, one process each, call
logs in `$DIR/fakes/<name>.log`), and GameMode joins the sandbox's own
session bus (`$DIR/r/bus`) as gamemoded does:

|Service|Template|At start|
|---|---|---|
|NetworkManager|`isla_network`|`enp6s0` plugged at 1 Gb/s ("Wired connection 1", connects); `wlan0` with Isla Home (WPA2, saved, connects), Cafe Aurora (open), Neighbor 5G (WPA2); 192.168.15.20 and .42 on 192.168.15.1, DNS 1.1.1.1 and 9.9.9.9|
|BlueZ|`isla_bluez`|adapter `hci0` "Isla sandbox", Studio Buds (paired, connected, 74%), MX Keys (paired, 58%), Pixel 9 (a phone: pairing compares 482915)|
|power-profiles-daemon (`org.freedesktop.UPower.PowerProfiles`)|`isla_power`|balanced, no holds|
|logind|`isla_logind`|session `isla` of the user on seat0 (Wayland, active), the user's `Display`|
|UPower|stock `upower`|no devices|
|polkit|`isla_polkit` (`fakes/polkit/`)|refuses every action; no agent until one registers|
|GameMode (`com.feralinteractive.GameMode`, session bus)|`isla_gamemode`|no games|

Isla's templates add what the stock ones lack: an access point accepts
only its PSK, and an activation takes 0.8 s, then fails as NetworkManager
does (the device FAILED with reason NO_SECRETS, which Quickshell turns into
`connectionFailed(NoSecrets)`); BlueZ pairs as bluetoothd does (below); a
power profile hold switches the profile; Suspend, PowerOff and Reboot (and
their `*WithFlags` forms, which systemctl calls first) only
log the call, and `fake session` lists them with the Lock*, Unlock* and
Terminate* calls and the session's own Lock, Unlock, Terminate and
SetLockedHint (as `Session.Lock`, ...). As in logind, `LockSession` and
`UnlockSession` (and `LockSessions`, `UnlockSessions`) emit the session's
`Lock` and `Unlock` signals, so `loginctl lock-session` reaches a locker,
the locker's `SetLockedHint` sets `LockedHint` with its
`PropertiesChanged`, and `GetSession` takes `auto`, `self` and `""` (the
caller's, here the one session) as well as its id. GameMode's games come and go only through `fake gamemode`
(`GameRegistered`, `GameUnregistered` and `ClientCount`). As in the real
daemons, a failed connect keeps its profile (the network becomes known, and
a retry with another PSK goes through `Update` and `ActivateConnection`,
unless it was added with `persist=volatile`), and a moment later the
strongest other saved network in range reconnects. `GetSettings` never
returns the PSK; `GetSecrets` does. `Settings.AddConnection` and `Update`
with autoconnect start an activation that checks the PSK like any other,
only on a device that is disconnected and available (radio on, cable in).
`Device.Disconnect`, `DeactivateConnection` and a connection's `Delete`
end its activation (DEACTIVATED, the device DISCONNECTED, the access point
and IP config gone, the global state recomputed). While activated a device
has an `IP4Config` (address, gateway, DNS) and Wi-Fi its access point's
bit rate, so `nmcli device show` has what the Network page's details
read. Setting `WirelessEnabled`
false makes `wlan0` UNAVAILABLE, drops its connection and empties the scan,
and true brings the networks back and reconnects; `Connectivity` follows
the connections (FULL while any device is activated, else NONE); `fake
wired unplug` drops the cable (no carrier, no speed, UNAVAILABLE) and
`plug` brings it back and reconnects; setting `ActiveProfile` by hand
releases every hold (`ProfileReleased`) and refuses unknown names.

```bash
$S run busctl --system tree org.bluez                 # the fake adapter and devices
$S run nmcli device wifi list                         # the fake access points
$S fake wifi                                          # one JSON line per network
$S fake wifi add "Office" --psk hunter22 --strength 90
$S fake wifi add "Lobby"                              # open
$S fake wifi remove "Office"                          # out of range; a saved connection stays
$S fake wifi add "Corp" --eap                         # WPA2 enterprise: no PSK joins it
$S fake wifi add "Far" --unreachable                  # listed, but out of range as it is joined
$S fake wifi strength "Cafe Aurora" 20                # the signal moves, as a rescan reports
$S fake wired                                         # the cable: plugged, speed, connected
$S fake wired unplug; $S fake wired plug --speed 2500
$S fake bt add "K380" --kind keyboard                 # pairing displays a passkey to type on it
$S fake bt type "K380"                                # the user types it on the keyboard (--code N: a wrong one)
$S fake bt add "Pad" --kind computer --io display-only --code 123456   # the agent types 123456
$S fake bt add "Old Keys" --kind computer --legacy --code 1234         # legacy: the agent types the PIN
$S fake bt add "Buds" --kind headphones --paired --connected --battery 40
$S fake bt cancel "Pixel 9"                           # the device gives up a pairing in progress
$S fake bt ask "Pixel 9" authorize                    # the device pairs from its side (the default agent is asked)
$S fake bt ask "Pixel 9" service                      # a device that is not trusted asks for audio
$S fake bt remove "K380"; $S fake bt agents           # agents with their capability, and the default
$S fake power set power-saver
$S fake power hold performance com.valvesoftware.Steam "Playing a game"   # prints the cookie
$S fake power release 1
$S fake session lock                                  # the Lock signal, as loginctl lock-session
$S fake session idle on; $S fake session active off; $S fake session sleep on
$S fake session auth on                               # Reboot, PowerOff and Suspend ask the fake polkit first
$S fake session                                       # the flags and the power, lock and terminate calls made
$S fake polkit allow org.freedesktop.NetworkManager.network-control
$S fake gamemode on                                   # a game (/usr/bin/steam, or the EXE given) starts under GameMode
$S fake gamemode off                                  # every game ends; `fake gamemode` lists them
```

Kinds for `fake bt add`: headset, headphones, speaker, mouse, keyboard,
gamepad, tablet, phone, computer. Anything else on the bus works too, through
dbusmock's `org.freedesktop.DBus.Mock` interface on each object (`busctl
--system call ... org.freedesktop.DBus.Mock ...`).

BlueZ pairing (`bt_pairing.py` beside the template), as bluetoothd does it:
`Device1.Pair` asks the agent registered from the caller's own connection,
else the default agent; an agent is never the default until it calls
`RequestDefaultAgent`, and leaves with its owner. The call follows Secure
Simple Pairing's table for the agent's capability and the device's IO
(`--io`: display-only, display-yes-no, keyboard-only, keyboard-display,
no-io; by default a keyboard is keyboard-only, a phone display-yes-no, a
computer keyboard-display, anything else no-io): a phone asks
`RequestConfirmation`, a keyboard `DisplayPasskey` (then `fake bt type`),
a display-only device `RequestPasskey`, a headset nothing (Just Works);
`--legacy` asks `RequestPinCode` (`DisplayPinCode` for a keyboard). The
code is `--code`, else one made from the name (`fake bt` lists it). A
right answer sets `Paired` and `Bonded` (the caller sets `Trusted`);
`CancelPairing` and `fake bt cancel` call the agent's `Cancel` and fail
`Pair` with `AuthenticationCanceled`, and an answer after that never
completes it. A display ends with the agent's `Cancel`, as BlueZ dismisses
it. Devices with `--battery` carry `org.bluez.Battery1`. `Connect` and
`Disconnect` set `Connected`, and `StartDiscovery` and `StopDiscovery` set
`Discovering`, each with its signal (the stock ones raise or leave the
property stale). As bluetoothd does, setting `Discoverable` on an adapter
that is not powered fails with `org.bluez.Error.NotReady`, and powering it
off clears `Discoverable` (`bt_adapter.py`).

The island's Bluetooth pairing agent is `isla-system` (from PATH, or
`ISLA_SYSTEM_BIN`): to try a helper built from the checkout, start the
sandbox with `--env ISLA_SYSTEM_BIN=$PWD/packages/isla-system/target/release/isla-system`
(after `cargo build --release` in `packages/isla-system`); `--env
ISLA_SYSTEM_BIN=false` runs the island without it (pairing then fails at
once with "Could not pair with ...", and the System glance hides).

The System glance reads the same helper's sampler, so it needs a
checkout's `isla-system` as above, and the checkout's graphs (`Isla.Graph`,
which the live session takes from its own `QML_IMPORT_PATH`):
`--env QML_IMPORT_PATH=$(nix build --no-link --print-out-paths .#isla-native)/lib/qt-6/qml`.
Start it with `--with-system-fakes` like any sandbox: the same helper is
the Bluetooth agent, which would otherwise register on the real system
bus. The sampler itself reads the host's `/proc` and sensors (read only),
so `nix run nixpkgs#stress-ng -- --cpu 2 --timeout 30` moves its CPU
numbers; the sandbox sets `ISLA_SYSTEM_GPU=0`, so the card shows its three
tiles as on a host without NVIDIA. For shots only,
`--env ISLA_SYSTEM_FAKE=1 --env ISLA_SYSTEM_GPU=1` replaces every number
with the concept's (an RTX 3060 Ti, two disks, chrome, slack, zed and
spotify on top). Super+M is `$S qs ipc call isla-system toggle`.

Tailscale: with the fakes the sandbox runs a fake tailscaled
(`sandbox/fakes/tailscaled.py`) on `$DIR/r/tailscaled.sock` and points
the checkout's `isla-system` at it (`ISLA_TAILSCALE_SOCKET`). Inside a
sandbox the helper only takes a socket under the sandbox's directory, so
without the fakes the Tailscale glance hides rather than reading the
host's tailscaled. The fake's tailnet is `example.ts.net`: this desktop,
four peers online (`homelab` an exit node) and three offline (`ipad` an
offline exit node). It lets changes through as the operator; `$S fake
tailscale operator off` makes it answer 403 like the host does for a
user who is not, and `state Stopped|NeedsLogin|NeedsMachineAuth|Running`,
`peer homelab offline` and `restart` (ends the watch streams, as a
restarting tailscaled) move it.

Wallhaven: the sandbox never reaches wallhaven.cc. With the fakes it runs
a fake Wallhaven (`sandbox/fakes/wallhaven.py`, its catalogue and images
in `wallhaven_art.py`) on `$DIR/r/wallhaven.sock`, and the checkout's
`isla-system` sends its curl requests there (`ISLA_WALLHAVEN_SOCKET`,
`curl --unix-socket`); inside a sandbox the helper only takes a socket
under the sandbox's directory, so without the fakes every Wallhaven
request answers `offline`. The fake answers `/api/v1/search` in the real
API's shape from 150 made up wallpapers (`fk0001` to `fk0150`: general,
anime and people; sfw, sketchy and nsfw; 1920x1080 to 5120x2880, some
21:9 and portrait), honouring the query, categories, purity, sorting
(random with a seed), order, atleast, resolutions, ratios and pages of
24. Thumbs and full images are PNGs it draws (a gradient with rings, a
hue per wallpaper). NSFW entries need the fake API key `fakekey12345678`;
any other key gets HTTP 401. `$S fake wallhaven mode NAME` makes full
downloads fail: `slow` (headers, then 40 s of nothing), `html`, `lie`
(image/jpeg holding HTML), `huge` (a 60 MB Content-Length), `chunked-huge`
(60 MB chunked), `error` (HTTP 500), back with `ok`; `redirect` answers
every path (the API, thumbs and full images) with a 302 to another host.
`$S fake wallhaven delay SORTING SECONDS` makes searches with that sorting
answer late (`delay toplist 3`, then Latest: two first pages finish out of
order; 0 clears it; `delay thumb TENTHS` slows each thumb by that many
tenths of a second), and `throttle PAGE` answers that page and later with
HTTP 429 (`throttle off`). `$S fake wallhaven stats` counts its search,
thumb and full requests (nothing should be fetched while the browser is
idle), the requests that named another host (`foreign`) or carried the
key outside the API (`keyOutsideApi`, always 0). Its log, with each
search's query, is `$DIR/fakes/wallhaven.out`.
The API key goes to a fake keyring (`tools/wallhaven/fake-secret-tool.sh`,
as `ISLA_SECRET_TOOL`, set with or without the fakes and honoured only
inside a sandbox): `$XDG_RUNTIME_DIR/fake-keyring/isla-wallhaven`, with
every call's arguments (never the key) in `fake-keyring/calls.log`.
`$S run sh -c 'touch "$XDG_RUNTIME_DIR/fake-keyring/off"'` makes it act as a
session with no Secret Service (the key form says no keyring runs);
removing the file brings it back.

Steam Workshop: the sandbox never reaches Steam or reads the host's Steam
folder. With the fakes it runs a fake Steam (`sandbox/fakes/steam/api.py`,
its catalogue in `catalogue.py`, its images in `art.py`) on
`$DIR/r/steam.sock`, and the checkout's `isla-system` sends its curl
requests there (`ISLA_STEAM_SOCKET`); inside a sandbox the helper only
takes a socket under the sandbox's directory, so without the fakes every
Workshop request answers `offline`. Host `api.steampowered.com` answers
`/IPublishedFileService/QueryFiles/v1/` in the real API's shape
(`publishedfileid` and `file_size` strings, `{"response":{"total":0}}`
with no array when nothing matches) from 500 made up Wallpaper Engine
items of every type (Video, Scene, Web, Application) and rating
(Everyone, Questionable, Mature) with genre and resolution tags,
honouring requiredtags, excludedtags, match_all_tags, search_text,
query_type 0, 1, 3 (with `days`), 9, 12 and 21, page and numperpage (24
asked, default 1, at most 100). The key is `0123456789ABCDEF0123456789ABCDEF`;
any other key, or none, gets Steam's HTTP 403 page. Some Video and
Everyone items are hostile, for isla-system's own filter: `result` 9,
banned, consumer appid 730, an id with a letter, previews on another host,
with userinfo, a port, curl glob characters or none, and titles with
control and bidi characters, a tab and an escape sequence, blanks only,
Japanese, or 169 characters. Previews (`/ugc/N/HEX/` on
`images.steamusercontent.com`) are JPEG, PNG and GIF drawings of 320x180
to 640x360. `$S fake steam mode NAME` changes the answers: `error` (HTTP
500 everywhere), `redirect` (a 302 to another host everywhere) and, for
previews only, `html`, `lie` (image/jpeg holding HTML), `huge` (3 MiB)
and `giant` (a 9000x9000 header); back with `ok`. `filter off` makes the
API ignore the tags (every type and rating comes back), `delay trend|popular|recent
SECONDS` makes searches of that sort answer late (`delay preview TENTHS`
slows each preview), `throttle PAGE` answers that page and later with
HTTP 429 (`throttle off`), and `stats` counts searches, previews,
forbidden (403) answers, `foreign` requests (another host or path) and
`keyOutsideApi` (the key anywhere but the API's query: always 0). Its log
is `$DIR/fakes/steam.out`, every key shown as `REDACTED`. The key goes to
the fake keyring as `fake-keyring/isla-steam`.
The fakes also lay out a Steam root at `$DIR/steam` (`ISLA_STEAM_ROOT`;
inside a sandbox isla-system takes no other): its
`steamapps/libraryfolders.vdf` lists `$DIR/steam` (apps 730),
`$DIR/media/SDDA/SteamLibrary` (apps 431960 and 730, the Wallpaper Engine
library, on a fake removable drive: `$DIR/media/.SDDA-store` bind mounted
on `$DIR/media/SDDA` inside the sandbox's namespace, a real mount) and
`$DIR/media/drive/SteamLibrary` (apps 228980, absent: an unmounted drive).
The WE library's
`steamapps/workshop/content/431960/` holds playable videos (2 s clips
made at start with ffmpeg into the drive's `clips/`, hardlinked: mp4, webm,
mkv, one in a subfolder, one with an upper case `VIDEO` type, a Mature
one, one with no title, one with a control and bidi title and 20 tags,
one with a 350 character title), `fake.mp4` whose bytes are no video
(listed playable; the native check refuses it), a scene, a web and an
application item, and the malicious cases (`sandbox/fakes/steam/library_cases.py`):
no, unknown or numeric `type`, no project.json, one of 100 KiB, bad JSON,
a JSON array, `file` with `..`, absolute, with a backslash, missing, empty
or with a line break, `file` a symlink out of the item or to a device
(`/dev/null`), a folder on its path a symlink, the item dir a symlink,
project.json a symlink or a FIFO, a missing file, a sparse 1.1 GiB
`.mp4`, an `.exe`, a FIFO and a folder named `.mp4`; plus `notanid`, a 21
digit dir and `readme.txt`, which listing skips.

For Settings > Games, `$DIR/steam/steamapps` also holds the appmanifests
and folders of four fake games (`sandbox/fakes/steam/games.py`): Cities:
Skylines II (a Unity exe through Proton, its crash handler and redist
beside it), Baldur's Gate 3 (several exes), Factorio (a native ELF at
`bin/x64/factorio`) and Hades, plus Proton 9.0 and Steam Linux Runtime 3.0,
which the library skips. Inside a sandbox isla-system never scans the
host's processes: the running games come from
`$DIR/games-running.json` (`ISLA_GAMES_RUNNING`), read every 2 s while the
page watches. `$S fake steam running default` (Cities: Skylines II with the
overlay loaded, Baldur's Gate 3 without it, "restart the game to apply"),
`one` or `none` rewrites it. Settings > Games writes MangoHud's files
under the sandbox's own `$DIR/config/MangoHud`, never the host's.

> **Warning: the fake library is hostile on purpose.** It holds a symlink
> to a device, two FIFOs (a read blocks forever), a 1.1 GiB sparse file
> and links out of their items. Never `cp`, `cat`, hash or read
> `$DIR/media` or `$DIR/steam` from a script or a glob: on 2026-10-25 a
> `cp` over `*/*.mp4` followed the device link (then `/dev/zero`) and
> filled the shared 32 GB `/tmp` in seconds. For test clips run `$S fake
> steam clips $DIR/wallpapers` (the three clean clips, nothing else); if
> you must copy from the tree, `find DIR -type f -size -100M` and `cp -P`.

Its build log is
`$DIR/fakes/steam-library.out`. `$S fake steam we off|on` rewrites the
vdf without or with 431960; `unmount` unmounts the drive and removes its
mount point, and `mount` makes the mount point, waits 2 s, then mounts
it, as udisks does in that order (the wait outlasts isla-system's settle,
so only the mount table can tell); `empty|fill` leaves no items or the
default set; `fresh` removes `steamapps/workshop` altogether (Wallpaper
Engine installed, nothing subscribed yet); `items N` keeps N synthetic
playable items (`1200000000` on, one clip hardlinked, for the 2000 item
cap: `items 2500`) beside the rest; `add` makes the workshop folders when
missing, builds one item in `workshop/downloads/431960` and moves it into
`content` in one rename, as Steam downloads one (it prints the id); and
`clips DIR` copies `clip.mp4`, `clip.webm` and `clip.mkv` from the drive
(mounted or not) into DIR (under `$DIR` only), for the Videos source.
While the picker or the Workshop page shows, `isladevworkshop source`
follows each of these by itself (isla-system's `workshopWatch`).
Get and Get a key run the fake xdg-open
(`tools/open/fake-xdg-open.sh`, as `ISLA_XDG_OPEN`, set with or without the
fakes): it opens nothing and appends its arguments, one line per call, to
`$DIR/fakes/xdg-open.log`.

```bash
$S fake steam mode giant      # previews claim 9000x9000
$S fake steam unmount         # the WE library's drive goes away
$S fake steam add             # {"added": "1300000001"}
$S fake steam clips $DIR/wallpapers   # three clean clips, nothing hostile
cat $DIR/fakes/xdg-open.log   # steam://url/CommunityFilePage/2183485629
```

Wallpapers: the sandbox shares `$HOME`, so inside one the wallpaper folder
is always `$DIR/wallpapers` (Wallpaper.qml ignores `wallpaperDir` and
`~/Pictures/wallpapers` there; copy test images in), isla-system refuses a
Wallhaven download into any folder outside `$DIR`, and the thumb cache is
`$DIR/cache/isla/wallhaven` (`XDG_CACHE_HOME`). Nothing a test downloads
lands in the user's folder, cache or keyring.

NixOS switch: the checkout's `isla-system` listens on
`$DIR/r/isla/switch.sock` (the sandbox's `XDG_RUNTIME_DIR`). `$S fake
switch` replays a recorded switch into it (`sandbox/fakes/switch.py`):
the start marker, 1.5 s of evaluating, a recorded `nix build` log of a
trivial derivation (`switch/switch-ok.jsonl`, 7 builds) stretched to
about 4 s, 2 s of activating, and the end marker. `fake switch units`
ends the same replay with status 4 (switched, some services failed);
`fail` replays a failing top derivation (`switch-fail.jsonl`), `chain` a
leaf failing under two parents (`switch-chain.jsonl`) and `eval` an
evaluation error thrown deep in a call chain (`switch-eval.jsonl`, its
stack frames first, as nix 2.34 logs it), each with status 1; `--speed N`, `--evaluate S` and `--activate S` change the
timing. It never runs nix. To record a new fixture, run a cheap `nix
build` with `--option json-log-path` pointing at a listening socket and
keep only the realise, copy, builds, build and substitute activities,
without any line that names a cache's URL.

The card's Switch (`modules.isla.nixos.switchCommand`, the island's
`ISLA_SWITCH_COMMAND`) runs `shell/services/nixos/switch.sh`, which in the
sandbox always starts its own session (never a unit of the host's user
manager) and runs only a command under the sandbox's directory. `start`
drops the live service's command and points it at `$DIR/fake-switch`,
`sandbox/fakes/switch_run.py`: about 12 s of build lines on stdout (into
`$DIR/r/isla/switch.log`, which the card's log tails) with the start
marker and a recorded nix log into the socket, then the fake polkitd's
request as update-sys's pkexec makes it (`org.example.update-sys.activate`,
a child of it as the subject, as pkexec is; start with `--with-system-fakes --env ISLA_POLKIT=1` so Isla's
dialog takes it; the password is `isla-test`, Cancel there ends the
switch with status 126, a refused password 127; while the switch waits for its password the islands are inside the dialog's grab, so a click on the pill or the card's Show log keeps the request), then 5 s of activation lines and the end marker.
`fake switch next ok|units|fail` picks how the next one ends: 0, 4 (with
switch-to-configuration's "the following units failed:" line), or 1
with a failed build that never asks for the password. The card's Cancel
(while it builds) sends SIGTERM, which exits 143. A run outlives a
`restart` of the island, which finds it again with its log.

```bash
$S fake switch next units      # the card's next Switch ends with failed services
$S qs ipc call isla-polkit status
cat "$DIR/r/isla/switch/state.json"   # running or ended, its pid and exit code
```

polkit (`fakes/polkit/isla_polkit.py`): `CheckAuthorization` answers from
`fake polkit allow`; agents register and unregister as with polkitd (one
per session, a second one refused, an agent gone with its connection,
`Changed` sent as agents come and go), so an agent started in the sandbox
registers with the fake and never for the real session. As polkitd's
GDBus does, it checks the calls' signatures: an object path (`o`) where
polkitd declares a string is `InvalidArgs`. Isla's agent is isla-system's
and is off unless `ISLA_POLKIT=1`, so start the sandbox with `--env
ISLA_POLKIT=1` (and a checkout's `ISLA_SYSTEM_BIN`, above) to try it.
`fake polkit begin` asks the registered agent as polkitd does
(`BeginAuthentication` with a fresh cookie) and prints the cookie; `fake
polkit cancel COOKIE` is polkitd's `CancelAuthentication`; `fake polkit
restart` plays polkitd restarting (its name goes with every agent and
request, and comes back a second later); `fake polkit` lists the agents
and every request with its end: `authorized` once the helper answered for
its cookie and the agent returned, `denied`, `restarted`, or the agent's
error. As polkitd 127, `begin` sends the agent only `polkit.subject-pid`
(`--pid`) and `polkit.caller-pid` (the fake's own); the dialog names the
subject by the executable the kernel reports for it. `fake session
display off` clears the user's logind `Display` and `on` sets it back:
with `fake session active off` and `fake polkit restart` the agent finds
no display session, and registers once `display on` says it appeared.

The real `polkit-agent-helper-1` never runs in the sandbox: it would check
the user's real password, and the namespace hides its socket and setuid
wrapper anyway. `start --with-system-fakes` points
`ISLA_POLKIT_HELPER` at `fakes/polkit/helper.py`, which speaks the real
helper's protocol and reports a success to the fake polkitd; isla-system
takes that variable only inside a sandbox whose system bus is its own.
Its passwords: `isla-test` succeeds, `isla-otp` asks a verification code
next (`123456`), `isla-locked` answers with PAM's "The account is locked
due to 3 failed logins.", `isla-hang` never answers (the agent gives up
after 60 s), anything else fails after 1 s. `fake polkit pam MODE` picks
the PAM stack it plays from the next conversation on: `password` (the
default), `info-first` (a fingerprint line, the password prompt 2 s
later), `refuse` (the account is locked, before any prompt).

```bash
$S fake polkit begin org.freedesktop.systemd1.manage-units --pid "$PID"   # the dialog; PID's ancestry names the app
$S fake polkit begin org.freedesktop.policykit.exec --pid "$PID" \
  --message "Authentication is needed to run \`/run/current-system/sw/bin/true' as the super user"
$S fake polkit begin org.example.two --user "$USER" --user root    # two users: the choice shows
$S fake polkit cancel isla-0123abcd4567
$S fake polkit pam info-first                                      # PAM speaks before it asks
$S fake polkit restart                                             # polkitd restarts: the request goes
$S fake polkit                                                     # agents and requests
$S qs ipc call isla-polkit status                                  # the dialog's state, never the password
```

To check that a run left the machine alone, note the host's state before
and after, read only, outside the sandbox's variables (a shell that sourced
the export lines has `DBUS_SYSTEM_BUS_ADDRESS` on the fakes):
`env -u DBUS_SYSTEM_BUS_ADDRESS nmcli radio`,
`env -u DBUS_SYSTEM_BUS_ADDRESS bluetoothctl show | grep Powered`,
`env -u DBUS_SYSTEM_BUS_ADDRESS powerprofilesctl get`.

## Audio

`--with-audio` starts a PipeWire, WirePlumber and pipewire-pulse of the
sandbox's own, on sockets in `$DIR/r`, with two null sinks, "Studio
speakers" (the default) and "Headset", and a null source, "Desk
microphone". Their configs are complete copies under `$DIR/audio`
(`PIPEWIRE_CONFIG_DIR`, `WIREPLUMBER_CONFIG_DIR`), so no drop-in of the
host's `/etc` or `~/.config` loads. WirePlumber runs without its ALSA,
Bluetooth and camera monitors, so the sandbox never opens a real sound
card, and nothing it plays reaches the host's PipeWire or speakers. It
implies `--with-system-fakes`: PipeWire's clients ask RTKit for realtime
on the system bus, which must be the fakes' (nothing answers there), never
the host's RTKit. Stream names are matched exactly.

```bash
$S run wpctl status                     # the null devices and the streams
$S fake stream add Music                # endless silence from an app named Music
$S fake stream; $S fake stream remove Music
$S run pw-play sound.wav                # any client works, through $S run
```

### In use: microphone, camera, screen share

The in-use dots on the resting pill and the Control center's "In use"
group read PipeWire and `isla-system`'s camera watch (a checkout's helper,
as above). These fakes stay inside the sandbox: its PipeWire, and a
stand-in camera under `$DIR/cameras`, which the sandbox's `isla-system`
watches instead of the host's `/dev` (`ISLA_SYSTEM_VIDEO_DIR`; inside a
sandbox the helper refuses any directory outside it). Names are letters,
digits, `.`, `_` and `-`.

```bash
$S fake capture add Discord             # Discord records the Desk microphone into /dev/null
$S fake camera add Meet                 # a test pattern Video/Source that Meet reads (GStreamer)
$S fake camera open Zoom                # Zoom holds $DIR/cameras/video0 open: the V4L2 path
$S fake share add Chrome                # Chrome reads a source named as xdph names it (media.name xdph-streaming-Chrome)
$S fake camera; $S fake share; $S fake capture   # what runs
$S fake camera remove Meet; $S fake camera close Zoom; $S fake share remove Chrome
```

Isla's share picker has its own flow: `$S qs ipc call isla pickShare
$DIR/answer ""` opens it, and choosing a screen records the grant (its
asker names a share read by Isla's own process).

## Window switcher

The sandbox's compositor carries Isla's Alt+Tab binds
(`modules/hyprland.conf`), so the virtual keyboard drives the switcher as
a real one would. Open a few windows (any Wayland client through
`hyprctl dispatch exec`, e.g. `foot` from nixpkgs), then:

```bash
$S hyprctl dispatch exec "[workspace 2 silent] foot -T two"
$S hold alt; $S key Tab; $S key Tab; $S key shift+Tab   # Alt held: steps
$S hold none                                            # Alt's release switches
$S key alt+Tab                                          # a quick tap: the previous window
$S hyprctl activewindow -j | jq .title
$S hyprctl dispatch movetoworkspacesilent "special:minimized,title:^two$"   # the Minimized group
```

`qs ipc call isla-switcher next` arms it without Alt held (it then ends on
Esc, Enter, any key but a lone modifier, a click, or the 10 s timeout).
`WINDOW=switcher@DP-2
tools/perf/frame-rate.sh 3 isla-switcher.next:isla-switcher.cancel` times
its open and close. Both sandboxes share the iGPU: time it while the
other one is idle, or the numbers drop for reasons of their own.
The polkit dialog's open and close the same way:
`WINDOW=polkit@DP-2 tools/perf/frame-rate.sh 3 "fake polkit begin
org.example.perf:isla-polkit.cancel"` (an action may be an `isla-sandbox
fake` command).

## Features

The sandbox's compositor carries the Super+/ bind (by keycode, `code:61`),
so `$S key super+slash` toggles the Features map on the focused monitor,
as does `$S qs ipc call isla-guide toggle` (`open WORDS`, close, status).
Typing searches, the arrows walk the lit rows, Enter opens one. The
Settings app's section is `$S qs ipc call isla-settings open features`.

`tools/guide/rows.py` clicks every row in both views through
`isladevguide` and checks each opened its feature. The screen tools need
their binaries on the sandbox's PATH (the `T` of "Screen tools" below,
`--env "PATH=$T:$PATH"`), and the window switcher a window
(`FOOT=.../bin/foot`, which it starts). Join the meeting, with no
joinable meeting in the sandbox, passes when the view closed and nothing
opened, as Super+Alt+J does there:

```bash
ISLA_SANDBOX=$DIR ISLA_SANDBOX_BIN=$(command -v isla-sandbox) FOOT=$T/foot \
  python3 tools/guide/rows.py map settings
# ok   map files ... 156 of 156 rows opened their feature
```

The drift check runs with no sandbox: `node tools/guide/drift-check.mjs`
(and `drift-test.mjs`, which plants each kind of drift).

## Workspace overview and alerts

The sandbox's compositor carries the Super+grave bind, so `$S key
super+grave` toggles the overview on the focused monitor, as does `$S qs
ipc call isla-overview toggle` (open, close, status). Spread windows over
workspaces on both monitors first:

```bash
for ws in 1 2 3; do for n in a b; do
  $S hyprctl dispatch exec "[workspace $ws silent] foot -T w$ws$n"
done; done
$S key super+grave; $S qs ipc call isla-overview status
```

A window asks for attention when it rings the bell with foot's
`bell.urgent` on: foot then requests activation, which Hyprland turns
into its `urgent` event for a window that is not focused. Start one on
another workspace and let it ring:

```bash
$S hyprctl dispatch exec "[workspace 3 silent] foot -o bell.urgent=yes -T Ring sh -c 'sleep 3; printf \"\\a\"; sleep 600'"
```

The pill flashes "Foot asks for attention" with workspace 3 on the
attention tint; going to workspace 3, or focusing that window, clears
it. `WINDOW=overview@DP-2 tools/perf/frame-rate.sh 3
isla-overview.toggle:isla-overview.toggle` times the overview's open and
close; it calls the IPC target, so the bind's own event path is cheaper
than what it measures.

The open's latency is measured inside: with `isladevframes start
overview@DP-2` recording, `isladevframes lead 3` answers the ms from
`Overview.open()` to each of the first three frames the overlay swapped
(call it before `stop`). The overview's surface stays mapped while closed
(card-sized and empty on the background layer: `hyprctl layers`), and its
grid stays built, hidden, with nothing capturing; only the first open on
a monitor builds it. The scrim maps afresh on every show, and again on a
`fullscreen`, `workspacev2` or `activespecial` event for its monitor while
it shows, since Hyprland keeps a layer under a fullscreen or maximized
window otherwise (`hyprctl dispatch fullscreenstate 2 0`, `fullscreen 1`,
`togglespecialworkspace`). The first open after a start pays the shaders'
compilation.

## Launcher modes

The launcher's modes run `cliphist`, `wl-copy`, `wl-paste`, `bwrap` and
`qalc` from the service's PATH and read the emoji names from
`ISLA_EMOJI_TEST` (`modules/home.nix`). Until a switch puts them in the
live service's environment, which the sandbox copies, hand them to the
sandbox, and run the clipboard watchers the module runs as user services:

```bash
T=$(nix build --no-link --print-out-paths nixpkgs#cliphist nixpkgs#wl-clipboard nixpkgs#libqalculate nixpkgs#bubblewrap nixpkgs#gawk | sed 's|$|/bin|' | paste -sd:)
export ISLA_EMOJI_TEST=$(nix build --no-link --print-out-paths nixpkgs#unicode-emoji)/share/unicode/emoji/emoji-test.txt
isla-sandbox start ./shell --with-system-fakes --env "PATH=$T:$PATH"
$S run bash -c "PATH=$T:\$PATH; exec wl-paste --watch bash $PWD/modules/clip-store.sh text" &
$S run bash -c "PATH=$T:\$PATH; exec wl-paste --type image --watch bash $PWD/modules/clip-store.sh image" &
$S run wl-copy "nix run .#quality"          # lands in the sandbox's cliphist
$S run wl-copy --sensitive "hunter22"       # a KeePassXC style copy: skipped
$S qs ipc call isla openLauncher; $S type ">" # the clipboard mode
$S qs ipc call isla toggleClipboard          # the same, as Super+V opens it
```

The history lives in the sandbox's `cache/cliphist/db`, the pins in its
`state/isla/`; nothing reaches the live clipboard. Enter (or a click)
pastes into the window that had the keyboard when the launcher opened
(`IslaState.launcherWindow`): the item is copied, the launcher closes, and
once Qt's application state turns inactive (the keyboard has left the
island) and that window is active again, `Paste` sends Hyprland's
`sendshortcut` to its address. Ctrl+V, or Ctrl+Shift+V to a terminal: a
case-insensitive match of `kitty`, `foot`, `alacritty`, `wezterm`,
`ghostty`, `konsole`, `ptyxis`, `console`, `terminal`, `xterm`, `rio` or
`st-256color` in the window's class or its process name (so `footclient`,
`org.gnome.Terminal` and a `kitty --class x` count). Opened from one of
Isla's own views (WhatsApp, Slack, Files, Settings, the panel), with no
window, or with focus elsewhere or the window closed when the paste is
due, the item is only copied; Shift+Enter only copies. qalc runs inside
`bwrap` (user namespaces, no setuid), the sandbox's XDG dirs bound read
only into it.

The sandbox's compositor has no Super binds; to drive Super+V and the
Super taps with the virtual keyboard, bind them as the real config does,
against the sandbox's own `qs -p`:

```bash
$S hyprctl keyword bindr "SUPER, Super_L, exec, qs -p $PWD/shell ipc call isla superTap"
$S hyprctl keyword bind "SUPER, V, exec, qs -p $PWD/shell ipc call isla toggleClipboard"
```

One Super tap toggles the launcher at once; a second within
`SuperTap.doubleTap` (300 ms), with nothing typed, turns it into the panel.

## Screen tools

The color picker runs `hyprpicker`, text from a region `grimblast` (its
slurp and grim) and `tesseract` from the service's PATH
(`modules/home.nix`); until a switch puts them there, hand them to the
sandbox. A window with known text and colour gives both something to
read; the sandbox's virtual pointer drives the lens and the selection:

```bash
T=$(nix build --no-link --print-out-paths --impure --expr 'with builtins.getFlake (toString ./.); with inputs.nixpkgs.legacyPackages.x86_64-linux; symlinkJoin { name = "t"; paths = [ hyprpicker grimblast wl-clipboard foot (tesseract.override { enableLanguages = [ "eng" "por" ]; }) ]; }')/bin
isla-sandbox start ./shell --with-system-fakes --env "PATH=$T:$PATH"
$S hyprctl dispatch exec "foot -o colors-dark.background=fb9769 sh -c 'echo Isla reads this; sleep 1d'"
$S qs ipc call isla-picker pick; sleep 1.5; $S move 1500 900; $S click
$S run wl-paste -n                              # #FB9769
$S qs ipc call isla-ocr grab; sleep 1.5; $S move 12 14; $S press; $S move 600 80; $S release
$S run wl-paste -n                              # Isla reads this
```

Escape cancels either with no result. With `ISLA_DEV=1`, `isladevtools
color "#FB9769"`, `text 12` (0: No text found) and `failed text` show
the results without running the tools, for shots and `frame-rate.sh`.

## Floating camera

The sandbox has no camera and none of the window rules. A clip stands for
one with `ISLA_DEV=1` and `ISLA_CAMERA_FAKE`; a path with no clip shows it
as busy, and without the variable there is no camera at all:

```bash
isla-sandbox start ./shell --env ISLA_DEV=1 --env ISLA_CAMERA_FAKE=/path/clip.mp4
$S hyprctl eval "dofile('$PWD/modules/hyprland.lua')"   # its rules; again after a start
$S qs ipc call isla-camera open; $S qs ipc call isla-camera set shape wide
$S qs ipc call isla-camera status
```

Move the pointer a few px between two drags: the compositor gives the
window the pointer back only on a motion.

## Lock screen

The lock screen is its own Quickshell process (`shell/lock.qml`) under a
supervisor (`modules/lock/isla-lock-session.sh`) that starts it again if
it dies while locked. On a desk it runs as `isla-lock.service`, a user
unit of its own, so the island or isla-idle stopping never takes it down.
The sandbox has no user manager: `tools/lock/sandbox-lock.sh` runs the
same supervisor directly, detached in its own session, after the same
shared flock check `isla-lock` makes. Use it as the island's
`ISLA_LOCKER` (its Lock and Suspend), its `ISLA_LOCK_BAKE` (the
backdrops, `bake`), isla-idle's lock, and for the lock's dev IPC.
`$S restart` restarts the island only and leaves the lock screen alone.

Its PAM config lives in `$DIR/pam`, never `/etc/pam.d`: `pam_exec` runs
the same script, which takes only the test password `isla-test`. `pam
twice` adds a second prompt (pam_stress's "STRESS Password: ", which wants
`4242`), `pam locked` refuses before asking with a message, as faillock
does in a lockout, and `pam error` makes PAM itself fail. The real
password and `pam_unix` are never involved. Start with the fakes, so the
locked hint and the session calls go to the fake logind, and a checkout's
`isla-system` (the island waits on its `locked` event before a suspend):

```bash
(cd packages/isla-system && cargo build --release)
ISLA_LOCKER=$PWD/tools/lock/sandbox-lock.sh ISLA_DEV=1 isla-sandbox start ./shell --with-system-fakes \
  --env "ISLA_LOCK_BAKE=$PWD/tools/lock/sandbox-lock.sh bake" \
  --env ISLA_SYSTEM_BIN=$PWD/packages/isla-system/target/release/isla-system
L="$S run $PWD/tools/lock/sandbox-lock.sh"
$L                                                  # lock (the island's Lock does the same)
$L ipc state                                        # secure, the hint, PAM, caps, layout, surfaces
$S type wrong; $S key Return                        # shakes: "That password did not work."
$S type isla-test; $S key Return                    # unlocks: exit 10, the supervisor clears the hint
$L pam twice; $L pam locked; $L pam error           # a second prompt; a lockout; PAM fails
$L pam ok; $L pam delay 2                           # works again; "Unlocking" for 2 s
$L ipc media "Vento Sul" "Os Vagalumes" true        # a fake player for shots
$L idle 20 10                                       # isla-idle: lock after 20 s, monitors off after 10 s
$S run loginctl lock-session                        # the fake's Lock signal: isla-idle runs the lock
$S fake session sleep on; $S fake session sleep off # PrepareForSleep: the lock's clock turns at once
$S fake session                                     # Session.SetLockedHint true, then false
$S run env ISLA_LOCK_CONFIG_TEST=$PWD/broken.qml $PWD/tools/lock/sandbox-lock.sh   # the watchdog
```

A `kill -9`, a `kill -SEGV` (the crash handler is off) or a `qs kill` of
the lock screen leaves the sandbox's outputs locked (ext-session-lock),
and the supervisor starts it again, which takes the lock back
(`allow_session_lock_restore`, set in the sandbox's compositor as the lock
option sets it on a desk); its log is `$DIR/isla-lock.log`. Pick the
sandbox's own process by its environment (`ISLA_SANDBOX_OWNED=$DIR`),
never a live one. A monitor that goes and comes back while locked gets a
surface of its own: `$S hyprctl output remove DP-4`, then `$S hyprctl
output create headless DP-4`. The backdrop is Isla's wallpaper (with
`ISLA_WALLPAPER=1`; without it the plain dark ground), baked by
the island into `$DIR/cache/isla/lock-SCREEN-KEY.png`: the sandbox has none,
so pick one with Isla's wallpaper on (the island bakes as it changes). The
facts the island leaves for the lock (`$DIR/r/isla-lock.json`: the
notifications waiting, the weather line) come from `isladevnotif` and
`isladevweather`; on a desk the quickshell service deletes the file as it
stops. A lock screen that does not lock within 10 s (`isla-lock.up` in the
runtime dir never appears: a broken entrypoint, a hang) is stopped by the
supervisor and counts as a crash; five in a minute end it.
`tools/lock/lock-perf.sh` times the unlock and lock-in motions (without
unlocking) and the lock's idle cost. The lock runs in its caller's
cgroup: in a `--slow-cpu` sandbox, lock through the island (`$S qs ipc
call isladevpower lock`), so it shares the island's capped scope.

## Screen recorder

The recorder (`shell/services/recorder/record.sh`) runs
`gpu-screen-recorder`, `slurp` and `jq` from the service's PATH; hand
them over as for the launcher modes. The real `gpu-screen-recorder`
cannot record there: its KMS capture needs `gsr-kms-server` with
CAP_SYS_ADMIN, which it asks for through `pkexec` ("pkexec must be setuid
root", the namespace's `no_new_privs`), and its EGL fails on the NVIDIA
card. So the sandbox records with `fakes/fake-gsr.sh` (`ISLA_GSR`, honoured
only inside a sandbox): ffmpeg, under nice 19 at 30 fps, encodes a small
test pattern scaled to the region's or monitor's size with VAAPI on the
iGPU's `renderD128` (the package's iHD driver, `ISLA_FAKE_GSR_LIBVA`),
x264 at 1280 wide at most without it, and a 440 Hz tone for the
microphone (`-a default_input`), 660 Hz for system audio
(`-a default_output`) or both mixed, until SIGINT finalizes the file;
the audio it was asked for is in the file's comment tag (`ffprobe -v
error -show_entries format_tags=comment FILE`). `--env ISLA_GSR=` tries the
real recorder. Files land in the sandbox's own `$DIR/videos/Isla`
(`XDG_VIDEOS_DIR`), never `~/Videos`. There is no user manager inside, so
the runner starts in its own session (`setsid`) instead of a transient
unit; either way it outlives `$S restart`, and `$S stop` ends it.

```bash
T=$(nix build --no-link --print-out-paths nixpkgs#gpu-screen-recorder nixpkgs#slurp nixpkgs#jq | sed 's|$|/bin|' | paste -sd:)
isla-sandbox start ./shell --with-system-fakes --env "PATH=$T:$PATH"
$S qs ipc call isla-recorder start monitor mic    # the focused monitor; none, mic, system, both or last
$S qs ipc call isla-recorder status               # recording, seconds, DP-2, monitor, mic, file
$S restart                                        # the glance finds it again
$S qs ipc call isla-recorder stop                 # "Recording saved"
$S qs ipc call isla-recorder start region none    # then drag with $S press/move/release
```

State is in the sandbox's `$XDG_RUNTIME_DIR/isla/recorder` (`pid`,
`lock`, `log`, `state.json`).

## Slow CPU mode

Isla must stay fluid with the CPU in power-saver at about 1 GHz.
`--slow-cpu` runs the sandbox's Quickshell (and its web views) in a
transient user scope (`systemd-run --user --scope`, no root) pinned to two
CPUs (`taskset`) with a CPU quota that gives each about 1 GHz of its top
clock: on this machine CPUs 2 and 4, P-cores at 5.1 GHz, so 39% of one
CPU (systemd stretches the 1 ms period it asks for to about 2.6 ms, still under a 240 Hz frame). `ISLA_SANDBOX_SLOW_CPUS` (a comma separated
list) and `ISLA_SANDBOX_SLOW_MHZ` change it; `$S restart` keeps the cap.
The compositor is not capped. It is an approximation: the quota slows the
work, not memory, and a single busy thread may use both CPUs' share (up to
about 2 GHz) while the other one idles.

`tools/perf/frame-rate.sh` measures the frame rate an island actually
achieves while a motion plays, and its GUI thread's busy share, through the
dev hook `isladevframes` (start the sandbox with `ISLA_DEV=1`). By default
it times the hub opening and closing and a glance page there and back:

```bash
ISLA_DEV=1 isla-sandbox start <checkout>/shell --slow-cpu
$S hyprctl keyword monitor DP-2,2560x1440@240,0x0,1; $S restart
ISLA_SANDBOX=$DIR tools/perf/frame-rate.sh 3
# toggleHome 238 fps, worst 6 ms, late 0.3, busy 31%  toggleHome (back) ...  glanceNext ...
```

Hyprland 0.56 answers that keyword `ok` but leaves the headless output at
60 Hz (`$S hyprctl monitors`): set the rate on the `monitor = DP-2, ...`
line of `$DIR/hyprland.conf` and `$S hyprctl reload` (the sandbox's
compositor, never the desk's) instead.

To compare a branch with main, export main's shell (no worktree needed)
and run both in the same mode, one right after the other:

```bash
main=$(mktemp -d); git archive origin/main shell | tar -x -C "$main"
for tree in "$main/shell" "$PWD/shell"; do
  eval "$(ISLA_DEV=1 isla-sandbox start "$tree" --slow-cpu)"
  isla-sandbox hyprctl keyword monitor DP-2,2560x1440@240,0x0,1; isla-sandbox restart
  tools/perf/frame-rate.sh 3; isla-sandbox stop
done
```

Drop `--slow-cpu` for the normal mode. `tools/perf/open-budget.sh` (next
section) counts instructions, which barely move with the CPU's clock, so it
needs no slow mode.

## Measuring the GUI thread's load

Everything an island computes for a frame (animations, springs, bindings,
layout) runs on Quickshell's GUI thread, on the CPU; the GPU only draws.
When that work outgrows a frame (4.2 ms at 240 Hz) the island stutters,
and slower CPU clocks (a power-saver profile) make it worse.
`tools/perf/open-budget.sh` measures it: it opens and closes each app on
DP-2 and reports, per app, their mean, and with nothing happening, the
share of the time the GUI thread was busy and the instructions it retired.

```bash
PERF=$(nix build --no-link --print-out-paths --inputs-from . nixpkgs#perf)/bin/perf
ISLA_SANDBOX=$DIR PERF=$PERF tools/perf/open-budget.sh 3
# Slack 21% 1601M  ...  mean 18% 1385M  idle 0% 1M
```

Set the desk's refresh rates first (above). Judge by the instructions: the
busy share moves with the host's load and CPU power profile, the instruction
count barely.
Compare two versions in the same sandbox, one right after the other.
It and `theme-switch.sh` (below) run `perf` inside the sandbox's namespace
(`$S run`): from outside its user namespace perf counts nothing, and every
app reads `0M`. They reach the sandbox through `isla-sandbox` on PATH,
and an installed one that predates the namespace (#27) runs perf outside
it, which reads `0M` too: point them at the checkout's build with
`ISLA_SANDBOX_BIN` (`nix build .#isla-sandbox -o /tmp/sb`, then
`ISLA_SANDBOX_BIN=/tmp/sb/bin/isla-sandbox`).

`tools/perf/theme-switch.sh` measures a theme switch the same way: it
opens the hub on DP-2 and the Control center on DP-4 (or the
`MONITOR:open:close` views given), flips the appearance between light
and dark (`isla appearance`) a few times, one second each, and prints each
flip's busy share and instructions, their mean and the idle pair.

```bash
ISLA_SANDBOX=$DIR PERF=$PERF tools/perf/theme-switch.sh 6
```

`tools/perf/files-stall.sh` measures the GUI thread's longest stall while
Isla Files goes to a big folder: a 1 ms timer on the GUI thread
(`isladevstall`, start the sandbox with `ISLA_DEV=1`) records its late
ticks, so the longest gap bounds the longest stall from above. Each
round starts in the folder's parent, which Files watches: nothing there
may change while it runs, or each change reloads it. The service caps
the JavaScript garbage collector's steps at 2 ms (`QV4_GC_TIMELIMIT`,
`modules/home.nix`); a sandbox inherits the service's environment, so
before a switch to that, start it with `--env QV4_GC_TIMELIMIT=2`.

```bash
mkdir -p /tmp/stall/big && (cd /tmp/stall/big && touch file-{1..10000}.txt)
ISLA_SANDBOX=$DIR tools/perf/files-stall.sh /tmp/stall/big 5
# open 1: max 6 over 6 5
```

## The palette writer

The writer (`docs/themes.md`, "Palette") runs only with
`ISLA_PALETTE_WRITER=1`, an `ISLA_*` variable the sandbox passes on. The
sandbox runs with the service's PATH, which has no matugen while the Home
Manager option is off: `ISLA_MATUGEN` points at one. Everything it writes
lands in the sandbox's XDG dirs, `hyprctl` reaches the sandbox's
compositor and `dconf` its own session bus; terminals and editors are
never signalled.
The crossfade is Isla.Fade's, from `isla-native` like the System glance's
graphs: without `--env QML_IMPORT_PATH=...` (below) a switch is instant
and the log says `theme switches without the crossfade`.

```bash
export ISLA_PALETTE_WRITER=1
export ISLA_MATUGEN=$(nix build --no-link --print-out-paths nixpkgs#matugen)/bin/matugen
eval "$(isla-sandbox start <checkout>/shell --with-system-fakes \
  --env QML_IMPORT_PATH=$(nix build --no-link --print-out-paths .#isla-native)/lib/qt-6/qml)"
$S qs ipc call isla-theme toggle             # light <-> dark
$S qs ipc call isla-theme status             # {"writer":true,"mode":"dark",...}
cat $DIR/config/isla/colors.json $DIR/config/hypr/isla-colors.conf
$S hyprctl getoption general:col.active_border
$S run dconf read /org/gnome/desktop/interface/color-scheme
$S qs ipc call isla-theme image ~/Pictures/wallpapers/some.png
$S qs ipc call isla-theme source wallpaper
$S qs ipc call isla-theme open               # the Settings app's Appearance
```

## The wallpaper

Isla's wallpaper layer and the Wallpaper page's picks run only with
`ISLA_WALLPAPER=1` (passed on like any `ISLA_*`). The sandbox's folder is
its own `$DIR/wallpapers` ("Wallpapers" above; HOME is shared, so the
real `~/Pictures/wallpapers` is never read or written): copy test images
in. The picks land in the sandbox's state.json. Thumbnails come from Isla
Files' core into the sandbox's `$XDG_CACHE_HOME/thumbnails`.

```bash
export ISLA_WALLPAPER=1 ISLA_PALETTE_WRITER=1
eval "$(isla-sandbox start <checkout>/shell)"
$S qs ipc call isla-wallpaper open           # the Wallpaper and theme page
$S qs ipc call isla-wallpaper next DP-2      # only DP-2 changes
$S qs ipc call isla-wallpaper random ""      # every output
$S qs ipc call isla-wallpaper status         # {"enabled":true,"DP-2":"...","DP-4":"..."}
$S shot DP-4 dp4.png
```

### Moving wallpapers

Shader wallpapers (`docs/wallpaper/README.md`) need this checkout's isla-native
on the import path (`nix build .#isla-native`, then `--env
QML_IMPORT_PATH=<out>/lib/qt-6/qml:...`); without it the picker offers no
shaders, which is also worth one start. Posters land in the sandbox's own
`$XDG_CACHE_HOME/isla/wallpaper/posters`. `--with-system-fakes` gives the
pause signals their fakes: power-profiles-daemon (`powerprofilesctl set
power-saver` inside `$S run`), logind's locked hint and GameMode.

```bash
$S qs ipc call isla-wallpaper shader aurora DP-2   # a shader on DP-2 only
$S qs ipc call isla-wallpaper pause DP-2           # held by hand; play lets go
$S qs ipc call isladevwallpaper state              # per output: reason, playing, fps, still, covered
$S qs ipc call isladevwallpaper reason DP-2        # "", "windows", "power-saver", ...
$S qs ipc call isladevwallpaper monitorsOff        # as Turn off monitors (no DPMS here); monitorsOn clears
$S qs ipc call isladevwallpaper rate 60             # the shaders' frame rate: 24, 30, 60 or display
$S qs ipc call isladevwallpaper speed 4             # the shaders' speed: 1, 2, 4 or 8
$S qs ipc call isladevframes start wallpaper@DP-2  # the wallpaper window's frames, then stop
```

With a shader playing on DP-2 and nothing else moving, `wallpaper@DP-2`
swaps about 30 frames a second (every `round(hz / 30)`th refresh) and
DP-4's island, DP-2's island and `wallpaper@DP-4` swap none. A tiled
window on DP-2's workspace (`$S hyprctl dispatch exec foot`; `$S run`
does not map it there) makes the reason `windows`, `hyprctl dispatch
fullscreen 1` `maximized` and `fullscreenstate 2 0` (Super+Shift+F)
`fullscreen`; Pause behind windows off (`isladevwallpaper behind 0`) plays through all
three.
`isladevwallpaper rate 24|30|60|display` sets the frame rate, `speed
1|2|4|8` the speed (the time a step adds, not the steps a second).

#### Videos

Video wallpapers need, besides this checkout's isla-native, this
checkout's player: `nix build .#isla-wallpaper-player`, then start with
`ISLA_WALLPAPER_PLAYER=<out>/bin/isla-wallpaper-player` in the caller's
environment (an `ISLA_*` variable, passed on). The sandbox renders on
Mesa (the iGPU): the player renders there too, on the processor (no
NVDEC; Graphics card falls back to it), and its bubblewrap gets the iGPU's
render node with the node's sysfs. The scope (MemoryMax, CPUQuota) is
skipped inside a sandbox, which has no user manager. Make test clips with
ffmpeg in `$DIR/wallpapers`, never download them (`packages/isla-wallpaper-player/tools/make-clips.sh`
draws clips the headless client can check); a file whose first bytes are
not a video, one over 1 GiB (`truncate -s 1100M`) and an mpeg4 `.mkv` give
the picker's three refusals. Thumbnails land in the sandbox's
`$XDG_CACHE_HOME/isla/wallpaper/videos`, posters with the shaders'.

```bash
$S qs ipc call isla-wallpaper video $DIR/wallpapers/clip.mp4 DP-2   # a video on DP-2
$S qs ipc call isladevwallpaper state      # slots[].video: {status, error, fps, decoder, hasFrame}
$S qs ipc call isladevwallpaper decoder cpu   # auto, gpu or cpu
$S qs ipc call isladevwallpaper cap 1      # Limit to 30 fps
$S fake gamemode on                        # stopped: every player exits, the posters show
```

One player per output plays (`pgrep -f bin/isla-wallpaper-player$`); a
pause (`isla-wallpaper pause DP-2`, a tiled window, Power saver) leaves
that output's frame on screen with no player, and play starts one again
where it stopped. `kill -9` on a player restarts it after 1 s. Hovering a
ready tile runs one Preview player until the pointer leaves.
`packages/isla-wallpaper-player/tools/` has the headless client (frames
checked without Isla), the bubblewrap prefix Isla uses (`bwrap-player.sh`)
and a soak of repeated starts.

`ISLA_VIDEO_NO_DMABUF=1` at start makes every dmabuf import fail, so the
memfd fallback runs (the log says "did not import" and "fell back to a
memfd"): pick, pause, play and `kill -9` work the same. Hostile players
for the flood checks are `nix build .#isla-wallpaper-player.flood`: point
`ISLA_WALLPAPER_PLAYER` at its `bin/isla-wallpaper-flood-frames` (valid
frames as fast as the socket takes them: killed on the 65th, "sent a Frame
out of order, unfenced or too fast", restarted three times, then the still)
or `bin/isla-wallpaper-flood-log` (legit frames, stderr flooded: 20 lines
logged, then the pipe closes and the video plays on). `frame-rate.sh`
during either reads the same as without.

## Focus

Focus reads and writes its folder (`/var/lib/focus`) through
`ISLA_FOCUS_DIR`, which `modules/focus/focus-apply.sh` honours too, with
`ISLA_FOCUS_HOSTS` for the hosts file and `ISLA_FOCUS_NOW` (an epoch) for
its clock. Run the apply script by hand, as yourself, on a scratch folder:
it stands in for root's timer and path unit, and never touches
`/etc/hosts`. A schedule around the current time keeps the block up.

```bash
F=$(mktemp -d); printf '127.0.0.1 localhost\n' >"$F/hosts"
cat >"$F/config.json" <<'JSON'
{"version":1,"schedule":{"days":[1,2,3,4,5,6,7],"start":"00:00","end":"23:45"},
 "sites":["x.com","reddit.com"],"apps":[{"name":"Foot","class":"foot"}]}
JSON
# root's loop: once a second here (nix shell nixpkgs#jq for jq)
while sleep 1; do ISLA_FOCUS_DIR=$F ISLA_FOCUS_HOSTS=$F/hosts bash modules/focus/focus-apply.sh >/dev/null; done &
eval "$(isla-sandbox start <checkout>/shell --env ISLA_FOCUS_DIR=$F)"
$S qs ipc call isla-settings open focus     # the Settings page
$S run foot                                 # closed at once, "Foot is blocked"
echo $(( $(date +%s) + 600 )) >"$F/pause-until"   # a pause, as Unlock writes
echo 0 >"$F/pause-until"                    # Block now; open foot windows close
# Time off: Take time off on the page writes "offUntil" to config.json;
# status.json says "offUntil" and nothing is blocked through that day
```

The Focus glance is on Home's hub (put it in the pill from edit mode); a
pause brings it to the front of the carousel. `locked.json` appears while
the window is open: edit `config.json` by hand to check that a removed
site stays in `status.json` until the window ends.

## The Settings app

`isla-settings` opens the app at a section (`sections.js`'s ids;
`open ""` keeps the last one). Every write stays in the sandbox:
Displays' resolution, scale and refresh rate go to the sandbox's Hyprland through
`hyprctl keyword monitor` and come back after 15 s unless kept; Keyboard
reorders the sandbox Hyprland's `input:kb_layout` (give it two layouts
first); Location writes the sandbox's `$XDG_CONFIG_HOME/isla/weather.json`;
Clipboard and privacy writes its state.json and wipes its own cliphist.
Pass `ISLA_XKB_RULES` for the layouts' names, as the Home Manager module
does. The headless outputs report one mode and no make or model, so
Displays' Resolution shows only the one in use: `isladevmodes` (dev
hooks) fakes a monitor's `availableModes` (preferred first), make and
model, and Hyprland still takes any mode on a headless output, so a pick
applies and reverts for real. `$S qs ipc call isladevmodes set DP-4
"640x480@59.94Hz,800x600@60.32Hz,1024x768@60.00Hz" ""` is a monitor whose
EDID was lost (the hint), `set DP-2 "2560x1440@59.95Hz,1920x1080@60.00Hz"
"AOC Q27G2SG4"` a whole one; `set DP-4 "" ""` drops the fake; `state`
prints each monitor's mode, scale, position, resolutions (the native one
with `*`), rates and countdown.

```bash
eval "$(isla-sandbox start <checkout>/shell --with-system-fakes \
  --env ISLA_NORDVPN=$PWD/tools/vpn/fake-nordvpn.sh \
  --env ISLA_DDCUTIL=$PWD/tools/display/fake-ddcutil.sh \
  --env ISLA_XKB_RULES=$(nix build --no-link --print-out-paths nixpkgs#xkeyboard_config)/share/X11/xkb/rules/evdev.lst)"
$S qs ipc call isla-settings open displays    # or network, location, keyboard, privacy, about, ...
$S qs ipc call isla-settings status           # {"screen":"DP-2","section":"displays"}
$S hyprctl keyword input:kb_layout us,br      # two layouts for Keyboard
$S qs ipc call isla-settings toggle           # Super+Shift+comma
```

Sound's card profiles come from isla-system (`audioCards`, which runs
pw-dump and parses it in the helper) and are set with pw-cli; the
sandbox's PipeWire has no cards, so `tools/audio/fake-pw-cards.sh` stands
in for both (its state and calls.log in
`$XDG_RUNTIME_DIR/isla-fake-pw-cards`; a file `fail` there fails the next
change). Its dump is two cards and a running sink over a real host's
graph, isla-system's scrubbed fixture, so the dump has a real size. The
helper inherits `ISLA_PW_DUMP` from the island; set `ISLA_SYSTEM_BIN` to
a checkout's build when the installed isla-system predates `audioCards`.
The sample rate writes PipeWire's settings metadata: run it with
`--with-audio`, so it is the sandbox's own PipeWire. Bluetooth's name and
Trusted go to the fake BlueZ (`--with-system-fakes`).

```bash
--env ISLA_PW_DUMP=$PWD/tools/audio/fake-pw-cards.sh \
--env ISLA_PW_CLI=$PWD/tools/audio/fake-pw-cards.sh --with-audio \
--env ISLA_SYSTEM_BIN=$(nix build --no-link --print-out-paths .#isla-system)/bin/isla-system
$S qs ipc call isla-settings open sound
$S run pw-metadata -n settings              # clock.force-rate after a pick
```

Lock and idle shows only where Isla's lock runs: start the sandbox as
the lock section above does (`ISLA_LOCKER=$PWD/tools/lock/sandbox-lock.sh`).
Its choices write the sandbox's `$XDG_STATE_HOME/isla/idle.json`
(`cat $DIR/state/isla/idle.json`), and Preview the lock screen locks the
sandbox (`isla-test` unlocks).

## Comparing the gestures with their mock

`tools/gestures/` drives the sandbox through the scenes of the gestures mock
(`isla-mocks/gestures-final`, SPEC section 10) and compares the results.
Start the sandbox with `ISLA_DEV=1` (the scenes use the dev IPC of
`shell/dev/`), then:

```bash
tools/gestures/run-scenes.sh rest open-home ws-flash  # no ids: all 87
tools/gestures/compare_report.py                      # /tmp/gestures-compare/index.html
tools/gestures/trace-shell.sh click-open              # per-frame deck trace (isladevtrace)
tools/gestures/trace-mock.sh open-home                # the same from the mock, agent-browser
tools/gestures/compare_traces.py click-open           # settle, overshoot, RMS, SVG plot
```

- Scenes are `tools/gestures/scenes/<group>.steps`, one `scene <id>` block per
  mock scene in a small step language (`lib/steps.sh` lists it: `ipc`,
  `glance`, `move @pill`, `drag`, `click`, `wait`, `shot`, `twomon`,
  `expect-unsupported`, ...). Each scene starts from a reset world
  (`lib/world.sh`) plus `scenes/base.steps`, the mock's fake data.
- The sandbox pointer is hidden (`cursor:invisible` in its own compositor) so
  it never shows in a shot.
- Manual verdicts go in `tools/gestures/verdicts.tsv`; the report adds
  automatic hints (the black shapes at the top of both shots, width and
  height deltas) and links the motion plots under their scene.
- Motions are `tools/gestures/motions.steps`. `isladevtrace start DP-2 PATH`
  and `stop` (`shell/dev/TraceDev.qml`) record one `deckState` line per frame,
  bubbles and ears included (`deck.bubbles.trace()`), plus the `gesture` and
  `hovered` flags. A motion may align on the pointer's `release` (drags) and
  cut at a window (`wheel`); `compare_traces.py --dir DIR --out DIR` also
  prints each curve's RMS as a fraction of its travel (a different spring
  versus a different end size) and, for a later movement, its start after the
  first one (hold and dwell times). Run the bubble motions last: a bubble
  removed while hovered can leave the deck hovered, its timers paused.
- A checkout that changes the sandbox runs its own build:
  `nix build .#isla-sandbox -o /tmp/sb` and `ISLA_SANDBOX_BIN=/tmp/sb/bin/isla-sandbox`.

## Home's hub

The panel is the hub (`mocks/home-hub`, option A, and its `PLAN.md`).
`tools/gestures/scenes/hub.steps` holds its scenes, played like the
gestures ones (`run-scenes.sh hub-open hub-busy hub-keys ...`); they set
`glancePill` empty, the slim carousel every user starts with, since
`isladevstate reset` puts the mock's glances in the pill. Three dev calls
check what a shot cannot:

```bash
$S qs ipc call isladevpanel hub DP-2           # {"open":true,"height":622,"sections":["status:3",...],"focus":"glances:4",...}
$S qs ipc call isladevpanel tile DP-2 timer    # opens a glance from the hub, as its tile does
$S qs ipc call isladevpanel chip DP-2 notif:1  # opens a live strip entry, as its chip does
```

Between the live strip and the footer is a widget grid
(`shell/panel/home`): `hub`'s `glances` lists the widgets drawn, in
reading order. `isladevstate setPref hubLayout null` goes back to the
default layout; to seed one, stop the shell and edit `hubLayout` in the
sandbox's `state.json`
(`{"version":1,"widgets":[{"id","size","x","y"}]}`). E enters edit mode
(Tab, arrows, S, Delete, A, Z); `ui-check --only flow-home-edit` drives
it. `tools/tray/fake_tray.py`'s items export no menu, so they cannot open
the panel's tray menu.

The panel stays under 640 px tall at 100%, less on a shorter screen, and
the grid scrolls inside it: 1920x1080 at interface size 150% leaves 720
layout px (`hub-dp4-150`). Measure the
open with `tools/perf/open-budget.sh 3 toggleHome:toggleHome` against the
same run on `main`.

The sandbox has no tray apps. `tools/tray/fake_tray.py N` puts N fake
ones on its bus (its header has the `run` line), enough to fill the tray
row past its "+N" button.

## Hidden views

Every view of the island (an Activity: an app, a card, the panel, an
OSD) stays in the island body under the pill while another one is on
screen. `Activity` turns itself off while hidden (`enabled: shown`): no
press, wheel, drop, key or cursor reaches it. Hover is not stopped by a
disabled ancestor, so a visible `MouseArea` with `hoverEnabled` or a
`HoverHandler` there keeps its own `shown` gate. After a change to a view,
check that nothing hidden is left live, on each monitor. Pointer handlers
are in no list QML can read, so the scan lists them through `Isla.Probe`
from `isla-native`: start the sandbox with
`--env QML_IMPORT_PATH=$(nix build --no-link --print-out-paths .#isla-native)/lib/qt-6/qml`,
or the scan answers `blind: ...` instead of a list.

```bash
$S qs ipc call isladevhidden scan DP-2   # [] when clean; else {view, kind, object, x, y, w, h, takes: ["press"|"hover"|"focus"|"grab"]}
```

## Annotate

Annotate draws with `Isla.Ink` from `isla-native`, which the sandbox
takes from its `QML_IMPORT_PATH` like the System glance's graphs; without
it the island says "Annotate is unavailable". `drag` draws: a left drag
along the points, timed by the input helper at a mouse's report rate.
The clipboard is the sandbox's own (`$S run`), and so are Pictures and
Videos: `XDG_PICTURES_DIR` and `XDG_VIDEOS_DIR` point at `$DIR/pictures`
and `$DIR/videos`, so Done and Capture never write into the
shared `$HOME` (`--env` may point them elsewhere). The sandbox draws its
pointer in software, into every screen copy: Annotate blanks it for the
frames it copies in.

```bash
ISLA_DEV=1 isla-sandbox start <checkout>/shell --with-system-fakes \
  --env QML_IMPORT_PATH=$(nix build --no-link --print-out-paths .#isla-native)/lib/qt-6/qml
$S move 1280 700; $S qs ipc call isla-annotate open    # on the focused monitor
$S drag 600 500 700 560 800 520 900 600                # a pen stroke, 240 Hz
$S qs ipc call isla-annotate status                    # {"phase":"drawing","tool":"pen","strokes":1,...}
$S qs ipc call isla-annotate copy                      # or Copy on the toolbar
$S run wl-paste -t image/png | file -                  # PNG image data, 2560 x 1440 (file runs outside)
$S qs ipc call isla-annotate done                      # copied, and saved to $DIR/pictures/Screenshots
$S hyprctl keyword monitor DP-4,1920x1080@60,2560x0,1,transform,1   # DP-4 turned, for a rotated session
```

`isla-annotate file PATH` opens an image under the toolbar, as the
screenshot notification's Edit does. Annotate is a screen tool
(`ToolRun`): while text from a region or the color picker runs, `open`
does nothing, and the other way round. Locking (the lock screen's
sandbox setup above, `isladevpower lock`) ends a session: `status`
reads phase "" once the locked hint is set, which needs the checkout's
`isla-system` (`ISLA_SYSTEM_BIN`). `tools/perf/ink-latency.sh` draws
strokes at 240 Hz and prints the time from each pointer event to the
swap of the frame that drew it (`isladevannotate`); run it at the desk's
rate (`hyprctl keyword monitor DP-2,2560x1440@240,...`), normal and
`--slow-cpu`, and `ink-latency.sh 1 240 2400` for a 10 s scribble.
Pixelate (`tool pixelate`) and Crop (`crop`, then `applyCrop` or
`cancelCrop`, or Enter and Esc on the layer) work on the screen and on a
file; `status` reports `pixels`, `crop` and `crops`.

## Capture

Capture (Print, Super+Shift+S) is an Annotate session in its "capture"
stage, so it needs `Isla.Ink` the same way, and the screen tools' PATH
for what the bar hands on (hyprpicker, grimblast and tesseract for
Super+Shift+X's own selection, foot for windows to click). The binds
send Hyprland's custom event (`hyprctl dispatch event 'isla-capture open
screenshot'`); the IPC takes the same words. Open on the shot's
notification opens Isla Viewer (below), Edit goes to Annotate and Folder
to `ISLA_XDG_OPEN`; the
notification's answer comes back to the island (`isla-notifications
invokeLatest` is its Open). Recording from the bar goes through the
recorder above, the fake gsr included.

```bash
$S hyprctl dispatch exec foot                          # a window to click
$S qs ipc call isla-capture open screenshot            # Area armed: $S drag, or $S click for the whole screen
$S qs ipc call isla-capture status                     # {"active":true,"mode":"screenshot","target":"area",...}
$S qs ipc call isla-capture shot monitor               # Shift+Print; `shot window` is Alt+Print
$S run wl-paste -t image/png | sha256sum               # the same bytes as the newest file in $DIR/pictures/Screenshots
$S qs ipc call isla-capture open record                # drag a region, then Enter (or Record)
$S qs ipc call isladevframes start annotate@DP-2       # the layer's own frames
```

Esc steps back: a pick list, then a recording's region, then the bar; a
countdown (Options, Delay) ends with Esc too and saves nothing.

## Isla Viewer

Isla Viewer decodes nothing in the island: its pictures and videos go
through this checkout's `isla-wallpaper-player` (View and Watch modes) and
show with `Isla.Viewer` from `isla-native`, so start the sandbox with both,
and `--with-audio` for a video's sound (its PipeWire's null sinks):

```bash
P=$(nix build --no-link --print-out-paths .#isla-wallpaper-player)
ISLA_DEV=1 ISLA_WALLPAPER_PLAYER=$P/bin/isla-wallpaper-player isla-sandbox start <checkout>/shell \
  --with-system-fakes --with-audio \
  --env QML_IMPORT_PATH=$(nix build --no-link --print-out-paths .#isla-native)/lib/qt-6/qml
$S qs ipc call isla-capture shot monitor; $S qs ipc call isla-notifications invokeLatest   # the shot's Open
$S qs ipc call isla-viewer open "$DIR/pictures/Screenshots/<file>.png"    # opened|missing|unsupported|locked
$S key Right; $S key 1; $S drag 1600 900 1300 700; $S key 0                # next, 100%, pan, fit
$S qs ipc call isladevviewer stats    # {"status":"ready","index":2,"count":6,"startMs":64,"zoomPercent":100,...}
$S run pw-top -b -n 2                 # the viewer's stream, R while a video plays
```

Put test media in `$DIR/pictures` and `$DIR/videos` (`XDG_PICTURES_DIR`,
`XDG_VIDEOS_DIR`), generated with ffmpeg, never copied from a glob over
the fake Steam library. `startMs` is the time from a source to its first
picture on screen. `isla-open viewer <path>` reaches the sandbox with
`ISLA_QS` set to its Quickshell (the `export ISLA_QS=...` line `start`
prints); without an answer it hands the file to `google-chrome-stable`.

The sound's offset from the picture: start with
`ISLA_VIEWER_SYNC_PROBE=1` and play a clip that flashes white and beeps
(1 kHz, 50 ms) on every whole second, e.g.

```bash
ffmpeg -f lavfi -i "color=c=black:s=1920x1080:r=60:d=300,drawbox=c=white:t=fill:enable='lt(mod(t,1),0.05)'" \
  -f lavfi -i "sine=f=1000:d=300:sample_rate=48000,volume='if(lt(mod(t,1),0.05),1,0)':eval=frame" \
  -c:v libx264 -pix_fmt yuv420p -c:a aac -shortest "$DIR/videos/sync.mp4"
```

The log then says, per second, `isla: sync probe: second N, sound X ms
after the picture`: the time a beep's first sample leaves the sink (what
is queued ahead of it, plus PipeWire's 1024-frame quantum) against the
time its second's first frame went to the render thread.

## Spotify's playback and lyrics

Spotify's position and lyrics move with `Isla.Playback` from
`isla-native` (the position interpolated, the lines parsed once per
track, the bars, the sung words and a break's dots moved in C++ every
frame), which the sandbox takes from its `QML_IMPORT_PATH` like the other
modules; without it the position moves only at each poll, the lyrics view
says "Lyrics are unavailable" and the line surfaces hide.
`ISLA_SPOTIFY_MOCK=1` plays the mock catalog, whose "Sal na Pele" has
word timing. `--qml-debug PORT` opens Quickshell's QML debugger, and
`tools/perf/binding-rate.sh` records through it the bindings, JavaScript
functions and signal handlers run per second, with their busiest sources:
with the lyrics view open and playing, nothing should run at the frame
rate. The debugger listens on every interface, so with `--qml-debug`
Quickshell runs in a network namespace of its own with only loopback,
which `binding-rate.sh` joins: nothing outside reaches the port, and in
that mode the island is offline too (weather, LRCLIB, the Spotify API's
real host; the mock catalog needs no network).

```bash
ISLA_DEV=1 isla-sandbox start <checkout>/shell --with-system-fakes --qml-debug 37210 \
  --env ISLA_SPOTIFY_MOCK=1 \
  --env QML_IMPORT_PATH=$(nix build --no-link --print-out-paths .#isla-native)/lib/qt-6/qml
ISLA_SANDBOX=/tmp/isla-XXXX tools/perf/binding-rate.sh 10
```

Long lists: `--env ISLA_SPOTIFY_MOCK_LIBRARY=large` grows the mock library
to 5,000 liked songs (dated over eight years), 320 followed artists (with
accented, digit, symbol and non-Latin names), 240 saved albums and 126
playlists, one of them, "Arquivo 2019" (`arquivo`), with 1,200 songs.
`spotifydev set '{"gonePlaylists":["arquivo"]}'` makes a playlist answer
404, to check that a restored page falls back to the one under it. The
lists draw only the rows in view with `Isla.Scroll` from `isla-native`
(the row window and the fast-scroll thumb, followed in C++); without it
they follow the scroll in QML bindings and log one warning. Where Spotify
was left (presentation, tab, query, sorts, pages, scroll, selection) is in
`$XDG_STATE_HOME/isla/spotify-place-mock.json` in mock mode, so start the
sandbox with a scratch `XDG_STATE_HOME` (`--env XDG_STATE_HOME=...`) to
begin from nothing; `spotifydev state` reports the browser's `scrollY`,
`first`, `last`, the bubble's `key`, the placeholder count and the page's
sort and progress.
`spotifydev set '{"errors":{"/me/tracks":429}}'` makes Liked's pages answer
429 with Retry-After `retryAfter` (`{"rateLimited":true}` does it for every
request), and the store's `calls` counts the library requests per path
(`{"calls":{}}` clears it), to see what a like or an A to Z sort costs.

## Mail

Mail's helper runs from its fixture in the sandbox (`ISLA_MAIL_FAKE=1`,
set by `start` unless `--with-real-mail`), so archives, marks and sends
change only its memory (`docs/mail/README.md`). Point it at this checkout's
build, with the dev IPC on:

```bash
(cd packages/isla-mail && nice cargo build -j4)
isla-sandbox start <checkout>/shell --env ISLA_DEV=1 \
  --env ISLA_MAIL_BIN=<checkout>/packages/isla-mail/target/debug/isla-mail \
  --env ISLA_MAIL_FIXTURE=<checkout>/packages/isla-mail/fixtures/mock.json
$S qs ipc call isla toggleMail                  # or Super+Shift+M once bound:
$S hyprctl keyword bind "SUPER SHIFT, M, exec, qs -p <checkout>/shell ipc call isla toggleMail"
$S key super+shift+m
$S qs ipc call isladevmail dump                 # accounts, view, rows, watched unread, settings
$S qs ipc call isladevmail fakeArrive '{"account":"<id>","from":{"name":"Ana Souza","email":"ana@example.com"},"subject":"Lunch?","text":"Friday at noon","category":"primary"}'
$S qs ipc call isladevmail fakeState <id> reauth     # reauth, mailOff, offline, ok
$S qs ipc call isla-settings open mail           # the Mail settings page
```

A `fakeArrive` shows a banner only when the notification settings let it
through (the default rule is Primary: a `promotions` arrival stays
silent); `dump`'s `watchedUnread` is Home's count on the Mail button.
Banner actions come back from notify-send: `$S qs ipc call
isla-notifications invokeLatest` presses the banner (Open).

## Google Drive

`start` points Isla Files' Google Drive at the fake rclone
(`tools/drive/fake_rclone.py`): `ISLA_RCLONE=$DIR/fake-rclone`, with its
state in `$DIR/drive` (`ISLA_FAKE_DRIVE`), seeded with two accounts,
`gdrive-pessoal` (Pessoal: 2 TiB, 64 GiB in Drive, 120 GiB in Gmail and
Photos, 14 invented root folders) and `gdrive-trabalho` (Trabalho). The
host's `rclone.conf` and Google are never touched. Every call the core
makes is appended to `$DIR/drive/calls.log`; sign in links go to the fake
xdg-open (`$DIR/fakes/xdg-open.log`), never a browser. Try this
checkout's core with `--env ISLA_FILES_BIN=<checkout>/packages/isla-files/target/debug/isla-files`.

```bash
# $HOME is shared: back up a folder made for the test, never the real ones.
mkdir -p "$DIR/Documents" && for i in $(seq 40); do head -c $((i * 50000)) /dev/urandom >"$DIR/Documents/file-$i.bin"; done
$S qs ipc call isla openFilesAt "$DIR/Documents"    # then Back up, Copy to Google Drive
$DIR/fake-rclone ctl status                         # the switches below, and the run length
$DIR/fake-rclone lsjson gdrive-pessoal:Backup -R    # what landed in the fake Drive
```

Each state of `docs/drive/README.md` from the host (`REMOTE` may be `*`,
every account; `off` undoes it):

|State|How|
|---|---|
|running|any backup or copy: it takes about 30 s whatever its size, with stats every second; `ctl seconds 120` slows it, `ctl seconds 0` makes it instant|
|failed, `signedOut`|`ctl signedOut gdrive-pessoal on`: every call fails with `invalid_grant`; Reconnect (3 s of pretend sign in) clears it|
|sign in refused|`ctl denied gdrive-pessoal on` (or `'*'` for a new account): Connect and Reconnect fail after their 3 s|
|waiting, `offline`|`ctl offline '*' on`: `dial tcp: lookup www.googleapis.com: no such host`, at start or in the middle of a run|
|waiting, `uploadLimit`|`ctl uploadLimit gdrive-pessoal on`: a run stops at 40% with `userRateLimitExceeded`|
|the Mirror's dry run|`ctl plant gdrive-pessoal:Backup/<hostname>/Documents 37`, then turn on Mirror for Documents: 37 files to remove|
|failed, `tooManyDeletes`|plant 60 files in a Mirror's destination, then a scheduled run (below): `--max-delete 50` stops it|
|start over|`ctl reset` (the fake's state only; `$DIR/config/isla/drive.json` keeps the backups)|

The `isla-drive-backups` timer is the Home Manager module's and does not
run in the sandbox: run what it runs by hand, inside the sandbox. A run
without `--manual` is a scheduled one (the backup's id is in
`$DIR/config/isla/drive.json`):

```bash
$S run <checkout>/packages/isla-files/target/debug/isla-files drive due
$S run <checkout>/packages/isla-files/target/debug/isla-files drive run <id>
```

Packed backups run the real restic (from the sandbox's package,
`ISLA_RESTIC`) on local repositories instead of the account's Drive:
`ISLA_RESTIC_LOCAL=$DIR/restic` makes each account's repository
`$DIR/restic/<account>`, and `start` writes a random test password to
`$DIR/restic-password` (`ISLA_RESTIC_PASSWORD_FILE`), so Packed is offered.
`--env ISLA_RESTIC_PASSWORD_FILE=` hides it (no password). A run, its
prune and its dry run work as on the desk; look inside with restic itself:

```bash
mkdir -p "$DIR/Frames" && for i in $(seq 300); do head -c 2000 /dev/urandom >"$DIR/Frames/$i.png"; done
$S qs ipc call isla openFilesAt "$DIR/Frames"    # then Back up, Packed
RESTIC_REPOSITORY=$DIR/restic/gdrive-pessoal RESTIC_PASSWORD_FILE=$DIR/restic-password restic snapshots
```

FUSE does not mount inside the sandbox: its namespace maps only the
user's uid, so the mount() fusermount3 makes is refused (EPERM) even with
`/dev/fuse` and the setuid wrapper there, and the sandbox has neither
(its `/dev` and `/run` are private) and runs with no_new_privs. `start`
sets `ISLA_RESTIC_MOUNT_FAKE=1`: `drivePackedMount` then restores each
tag's latest snapshot once into `$XDG_RUNTIME_DIR/isla/packed/<account>/tags/<tag>/latest`
(beside empty `hosts`, `ids` and `snapshots`), the same paths a real
mount shows, without the dated versions; the idle stop empties it. The
repositories live outside the fake Drive, so the `Backup/Packed` folder
(`"packed": true`) only shows once linked into it:

```bash
mkdir -p "$DIR/drive/remotes/gdrive-pessoal/Backup"
ln -s "$DIR/restic/gdrive-pessoal" "$DIR/drive/remotes/gdrive-pessoal/Backup/Packed"
```

`waiting`, `locked`: start the sandbox with `--env ISLA_RESTIC=<script>`,
a script that exits 0 for `cat config` and otherwise prints restic's
`exit_error` line with code 11 ("repository is already locked") and exits
11 (`packages/isla-files/tests/drive_packed.rs` has one); each `drive due`
then tries again.

The fake Drive's big files (the movies, the ISO) are sparse: never `cp`
`$DIR/drive` without `--sparse=always`, or it writes gigabytes of zeros to
the shared `/tmp`.

Quick Look on Drive files: the fake answers `serve http` (a real local
server with byte ranges, 404 outside the token it reads from
`RCLONE_BASEURL`), `cat --count`, `lsjson --stat` and `copyto` into a local
folder (instant, and stopped with rclone's error and exit 8 past
`--max-transfer`), from the same fake Drive. The seeded
files are zeros (or their name repeated), so plant real media first; a
`copy` from the host keeps the real bytes (`ctl seconds 0` first, or it
takes the run length):

```bash
$DIR/fake-rclone ctl seconds 0
$DIR/fake-rclone copy ~/Pictures/photo.jpg gdrive-pessoal:Preview
$DIR/fake-rclone copy ~/Videos/clip.mp4 gdrive-pessoal:Preview
$DIR/fake-rclone copy ~/Documents/paper.pdf gdrive-pessoal:Preview
$DIR/fake-rclone copy ~/notes.md gdrive-pessoal:Preview
```

Then in Files open the Pessoal place, then `Preview`, select a file and
press Space: the picture and the video stream from the fake's server (its
`serve http` line is in `$DIR/drive/calls.log`), the text comes from `cat`,
and the PDF is copied into the core's `$XDG_RUNTIME_DIR/isla/drive-preview/`.
`Books/Atlas Ilustrado.pdf` (96 MiB) shows the too big state (from
the kept listing, or `lsjson --stat` when its folder was not listed);
`ctl signedOut gdrive-pessoal on` or `ctl offline '*' on` before the first
preview of a session makes the server's start fail, and turned on later the
running server answers 500. Try the fake's server by hand:

```bash
RCLONE_BASEURL=/t0ken $DIR/fake-rclone serve http gdrive-pessoal: --addr 127.0.0.1:0 --read-only &
# NOTICE: Google drive root '': HTTP Server started on [http://127.0.0.1:PORT/t0ken/]
curl -r 0-99 -D - -o /dev/null "http://127.0.0.1:PORT/t0ken/Preview/clip.mp4"   # 206, Content-Range
```

## Automated UI checks

`nix run .#ui-check` boots a sandbox, shoots each shell state against goldens
and the mock specs, and runs the micro-interaction flows. See
`tools/ui/README.md`.
