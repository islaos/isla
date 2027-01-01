# isla-system protocol

JSON lines over stdio. The island
(`shell/services/core/IslaSystem.qml`) starts one long-running helper and
writes one request per line to its stdin; the helper writes replies and
events, one per line, to stdout. Logs go to stderr and never carry a code,
a PIN or a password.

```
request  {"id": 7, "cmd": "answer", "request": 3, "accept": true}
reply    {"id": 7, "ok": true, "result": {}}
error    {"id": 7, "ok": false, "error": "notFound", "message": "..."}
event    {"event": "request", "request": 3, "kind": "confirm", ...}
```

Replies can arrive in any order. At start the helper emits
`{"event": "ready", "version": "0.1.0"}`.

Error codes (`error`): `offline` (no system bus, or a sandbox's fence:
inside an isla-sandbox, `ISLA_SANDBOX_OWNED` set, the helper connects to the
system bus only when `DBUS_SYSTEM_BUS_ADDRESS` points inside that sandbox's
directory), `notFound` (no such
pairing request, device, display session or hold), `invalid` (bad
fields), `unknown` (an unknown command), `failed` (the service refused;
its own words in `message`), `denied` (tailscaled refused a prefs change
to a user who is neither root nor its operator), the Wallhaven and
Workshop codes (Wallhaven and Workshop below) and the pairing results below.

The helper is organised by area (`src/bluez/`, `src/polkit/`,
`src/login.rs`, `src/locked.rs`, `src/sleep.rs`, `src/power.rs`,
`src/gamemode.rs`, `src/camera/`, `src/sampler/`, `src/tailscale/`,
`src/wallhaven/`, `src/workshop/`, `src/games/`, `src/switch/`, `src/audio/`;
`src/monitors/`, `src/peripherals/`;
`src/web/` holds what Wallhaven and the Workshop share: the curl runner,
the id map, the keyring calls and the thumbnail queue). Each area handles its own
commands. Every call to a service runs on its own thread, so stdin is
never blocked; the sampler (System sampler below), Tailscale, Wallhaven
and the Workshop (each behind its own fence), Games (fenced like the
Workshop), the switch listener, the sound cards and Monitors (fake ones
there) need no system bus and run inside a sandbox too.

## Bluetooth

The helper serves an `org.bluez.Agent1` at `/org/isla/bluez/agent` on the
system bus with the `KeyboardDisplay` capability. Every question bluetoothd
asks becomes a `request` event; the island answers it with `answer`.

### Registration

- The agent registers with `org.bluez.AgentManager1` at start and again
  every time `org.bluez` gets a new owner (bluetoothd restarted). It waits
  on `NameOwnerChanged`; nothing polls.
- **Not the default agent** unless asked: one bluetoothd allows a single
  default agent, which another agent may hold.
  As a plain agent it still gets every question about the pairings it
  starts itself (`pair` below): BlueZ asks the caller's own agent first,
  then the default one. Incoming pairings and `AuthorizeService` go to the
  default agent.
- `ISLA_BT_DEFAULT_AGENT=1` in the helper's environment, or the request
  `agent {"default": true}`, makes it the default (`RequestDefaultAgent`).
  `agent {"default": false}` gives the default up by registering again as
  a plain agent. The Home Manager option `modules.isla.bluetooth.defaultAgent`
  (on by default) sets the variable on the quickshell unit, whose child the helper is.
- `{"event": "agent", "registered": true, "default": false}` reports each
  change.
- Calls from anyone but the owner of `org.bluez` are refused.
- The trust boundary on the island's side is the helper's stdin: any
  process running as the same user can open `/proc/<pid>/fd/0` and write
  an `answer`. That is the usual limit of a same-user stdio helper (such a
  process could also drive the user's session directly), and nothing here
  tries to defend against it; BlueZ itself only takes answers from the
  agent's own connection.

### Requests

```
{"event": "request", "request": 3, "kind": "confirm",
 "device": "/org/bluez/hci0/dev_AA_BB_CC_DD_EE_FF",
 "name": "Pixel 9",          // the device's alias, at most 128 characters, raw
 "code": "482915",           // confirm, displayPasskey, displayPinCode
 "service": "audio",         // service only
 "started": true,            // the island's own pairing (its `pair` request)
 "timeout": 30}              // seconds until it declines by itself
```

The name is the device's own and untrusted: the island makes it safe to
show (`shell/services/bluetooth/names.js`) as it does every device name.
`started` false means a device started it (an incoming pairing, a
profile): the island does not take the keyboard for it until the card is
clicked.
```

|Kind|BlueZ call|The island shows|Answer|
|---|---|---|---|
|`confirm`|RequestConfirmation|the code to compare|accept or decline|
|`authorize`|RequestAuthorization (incoming pairing, no code)|a question|accept or decline|
|`service`|AuthorizeService from a device that is not paired and trusted|the profile|accept or decline|
|`pinCode`|RequestPinCode|a PIN field|accept with `pin`: 1 to 16 letters or digits|
|`passkey`|RequestPasskey|a 6 digit field|accept with `pin`: 1 to 6 digits|
|`displayPasskey`|DisplayPasskey|the code to type on the device, Cancel|decline cancels the pairing|
|`displayPinCode`|DisplayPinCode|the PIN to type on the device, Cancel|decline cancels the pairing|

`AuthorizeService` from a paired and trusted device is allowed at once, as
GNOME does, and never reaches the island.

`{"cmd": "answer", "request": 3, "accept": true, "pin": "1234"}` answers.
**Default deny:** BlueZ hears a rejection for a decline, an answer with a
PIN or passkey of the wrong shape (`invalid`, and the request keeps
waiting), no answer within 30 s, the island going away (stdin closed: every
waiting request is rejected, then the agent unregisters), and the helper
going away. An answer for an unknown request accepts nothing (`notFound`).

`{"event": "withdrawn", "request": 3, "reason": "timeout"}` ends a request
the island did not answer: `timeout`, `cancelled` (BlueZ called `Cancel`,
the device gave up), `closed` (the island went away) or `ended` (the
pairing it belonged to finished, for the display kinds). BlueZ's `Cancel`
names no request: it ends the requests BlueZ waits on, or when none waits,
the displays. A display that ends any way but its pairing finishing calls
`CancelPairing`.

Floods: a device that already has a request waiting gets the next one
rejected (a repeated display for the same device is the same request); at
most 3 requests wait at once; of the requests for pairings the island did
not start, a device may ask 3 times a minute and every device together 10
times; at most 32 devices are remembered, each forgotten once it has
nothing left in the minute.

### Pairing

- `{"cmd": "pair", "device": "/org/bluez/hci0/dev_..."}` calls
  `Device1.Pair` from the helper's connection, so the questions come to
  this agent even while it is not the default. While the agent is not
  registered it fails at once with `offline` (BlueZ would ask another agent,
  or none). It replies when the pairing
  ends: `{}` once paired (the helper then sets `Trusted`, as GNOME does),
  else an error: `rejected` (declined or timed out on either side),
  `cancelled`, `timeout`, `exists` (already paired), `busy` (a pairing is
  in progress), `notFound`, `failed`.
- `{"cmd": "cancelPair", "device": "..."}` calls `Device1.CancelPairing`.

## Polkit

With `ISLA_POLKIT=1` (Isla's `modules.isla.polkit.enable`) the helper is
the session's polkit authentication agent: it serves
`org.freedesktop.PolicyKit1.AuthenticationAgent` at `/org/isla/polkit/agent`
on the system bus. Without the variable it serves nothing, and the
commands below answer `offline`.

### Registration

- `Authority.RegisterAuthenticationAgent(subject, locale, object_path)`,
  signature `(sa{sv})ss`: polkitd declares the path a string, and its
  GDBus refuses an object path (`o`) with `InvalidArgs` (a unit test
  pins both calls' signatures; `UnregisterAuthenticationAgent` is
  `(sa{sv})s`). The subject is `("unix-session", {"session-id": id})`,
  the user's display session found as for logout (Session below); polkitd
  accepts it from a process outside any session (a user service) because
  it finds that process's session the same way (its user's display). The
  locale is `C`, so polkitd's messages come in English as the island's
  words do.
- It registers at start, every time `org.freedesktop.PolicyKit1` gets a
  new owner, and, while not registered, on every `Authority.Changed`
  polkitd sends (as any agent registers, unregisters or vanishes) and
  every change of the user's logind `Display` (a display session that
  appears after the island started; only from logind's name owner). It
  waits on those signals and polls nothing.
- polkitd takes one agent per session. While another one holds it,
  registering fails: the helper logs it once and takes the session as
  soon as the other agent leaves (`Changed`).
- polkitd going away withdraws every open request, queued or shown (their
  cookies died with it); the new polkitd gets the agent again.
- `{"event": "polkitAgent", "registered": true}` reports each change.
- The island going away (stdin closed) cancels every request and
  unregisters.
- Calls from anyone but the owner of `org.freedesktop.PolicyKit1` are
  refused (`NotAuthorized`).

### Requests

polkitd's `BeginAuthentication` waits its turn: one request is on the
island at a time, the others wait in the order they came. Its turn
starts with:

```
{"event": "polkitRequest", "request": 1,
 "action": "org.freedesktop.systemd1.manage-units",
 "message": "Authentication is required to restart 'bluetooth.service'.",
 "icon": "",
 "name": "systemctl",
 "wants": "restart bluetooth.service",
 "program": "systemd-257.6/bin/systemctl",
 "pid": 48213,                         // polkit.subject-pid, or null
 "ancestry": [{"pid": 48213, "name": "systemctl", "exe": "/nix/store/...-systemd-257.6/bin/systemctl"},
              {"pid": 4790, "name": "zsh", "exe": "..."}, {"pid": 4781, "name": "ghostty", "exe": "..."}],
 "identities": [{"uid": 1000, "name": "aly", "fullName": "Aly", "me": true}],
 "identity": 1000}
```

- polkitd 127 sends the agent two details, `polkit.subject-pid` and
  `polkit.caller-pid`, and nothing a process could have chosen; the agent
  reads only the subject's pid. Everything else comes from the kernel.
- `program`: the executable the kernel reports for the subject
  (`/proc/<pid>/exe`), "" when it cannot be read (another user's process,
  or gone); a Nix store path without its `/nix/store/<hash>-` prefix, so
  the package and the file name fit the Details row. pkexec's own request
  names pkexec's parent (its subject): "zsh wants to run ...".
- `name`: the program's file name; for a multi-call binary (coreutils,
  busybox, toybox, uutils) with the tool argv[0] names: "coreutils (as
  sleep)"; argv[0], which the process chooses, never stands alone.
  `wants`: polkit's message without its "Authentication is required to",
  "" when the message has another shape. The island's title is "{name}
  wants to {wants}", the name made safe and isolated
  (`shell/services/text/names.js`), else the message itself.
- `ancestry`: the subject and its parents from `/proc/<pid>/stat`, nearest
  first, at most 32, each with its executable's full path (`exe`) and name
  as above ("" when unreadable; Nix's `.name-wrapped` is `name`), never
  `comm`, which a process sets itself; the island matches them to a
  window's pid for "Started from".
- Every string shown comes without control, bidi or other format
  characters, private use characters, and cut short.
- `identities`: the `unix-user` identities polkitd allows (it expands
  groups into their users), each once. The first one asked for is the
  island's own user when listed, else polkitd's first.

Then the helper's conversation, as libpolkit-agent-1 holds it:

```
{"event": "polkitPrompt", "request": 1, "prompt": "Password: ", "echo": false}
{"event": "polkitMessage", "request": 1, "text": "...", "error": true}
{"event": "polkitFailed", "request": 1}
{"event": "polkitEnd", "request": 1, "result": "allowed"}
```

- `polkitPrompt`: PAM asks (`PAM_PROMPT_ECHO_OFF` or `_ON`, `echo` true
  for a response that may show as typed). A conversation may ask more
  than once (a password, then a code).
- `polkitMessage`: `PAM_ERROR_MSG` (`error` true) or `PAM_TEXT_INFO`.
  Nothing counts tries: a count of tries left reaches the island only
  when PAM's own words say it.
- `polkitFailed`: PAM refused a response; a new conversation starts for
  the same user, as polkit's own agents do, and asks again.
- `polkitEnd`: `allowed`, `cancelled` (the island), `withdrawn` (polkitd's
  `CancelAuthentication`, or polkitd gone), or `failed` with a `reason`
  (`helper`: it could not start or ended before any response; `timeout`:
  it sent nothing for 60 s; `unknown user`, `no user`). Only `allowed`
  returns success to polkitd; anything else is an error (`Cancelled` or
  `Failed`), answered at once. A request polkitd cancels while it waits is
  never shown. A `failed` one keeps the island's turn until its card is
  dismissed (`polkitCancel`), polkitd goes away, or 120 s pass: the next
  request waits behind its error.

Commands, each `{}` or `notFound` (no such request):

- `{"cmd": "polkitAnswer", "request": 1, "response": "..."}`: the response
  to the helper's prompt, once per prompt. `notAsked` while the helper is
  not asking (before its first prompt, as with a fingerprint first, or
  after the answer went): nothing reaches the helper, and the island keeps
  the text for the next prompt. `invalid` when longer than 511 bytes (the
  helper's PAM_MAX_RESP_SIZE) or holding a line break.
- `{"cmd": "polkitIdentity", "request": 1, "uid": 0}`: authenticate as
  another listed user; the conversation starts again for them.
- `{"cmd": "polkitCancel", "request": 1}`: ends the request, or dismisses
  a failed one.
- `{"cmd": "polkitResolve", "command": "kitty", "exe": "/nix/store/.../bin/kitty"}`
  replies `{"same": true}` when a desktop entry's command runs that very
  program: the command resolved through PATH (a bare name) and links to a
  canonical file equals `exe`, or is the Nix wrapper of it
  (`.<name>-wrapped` in the same directory). The island names the origin
  by the entry only then.

### The helper and the password

- The helper is polkit's own: `/run/polkit/agent-helper.socket` (the
  user's name, then the cookie, one line each), else
  `/run/wrappers/bin/polkit-agent-helper-1 USER` (the cookie on stdin).
  Each response goes as one line. The helper runs PAM and, on success,
  tells polkitd itself (`AuthenticationAgentResponse2`): the agent never
  vouches for anyone, so a bug in it can fail or mislabel a request but
  never allow one. Lines from the helper are C-unescaped and at most 4096
  bytes; a longer one, or the helper closing, ends the conversation.
- The password: the island sends it once, in `polkitAnswer`. The helper
  takes it out of the parsed request into a buffer zeroed on drop
  (`zeroize`), writes it to the helper from another zeroed buffer, and
  zeroes every stdin line once handled. It is never logged, never part of
  a reply or an error (`invalid` says only that it is too long). Copies
  the helper does not own (the kernel's pipe, `BufReader`'s buffer until
  overwritten, serde's scratch for escaped strings) are out of its reach.
  On the island the field empties once the helper took the text and on
  every failure, and the text is never kept in a property
  (`shell/services/polkit/Polkit.qml`). It is sent only while the helper
  asks, and only once the dialog has armed (600 ms with no key or click,
  the field emptied as it arms), so typing meant for another window never
  becomes a try.
- Inside an isla-sandbox the real helper is never run: it would check the
  user's real password through PAM. Only `ISLA_POLKIT_HELPER`, an absolute
  path to a fake that speaks the same protocol (`sandbox/fakes/polkit/`),
  and only behind the sandbox's fence (`ISLA_SANDBOX_OWNED` set and
  `DBUS_SYSTEM_BUS_ADDRESS` inside it); without it every request fails.
  Outside a sandbox the variable is ignored.

## Session

`{"id": 1, "cmd": "session", "action": "suspend"}` asks logind
(`org.freedesktop.login1` on the system bus) for a session action and
replies `{}` once logind accepted the call:

|Action|logind call|
|---|---|
|`suspend`|`Manager.Suspend(true)`|
|`poweroff`|`Manager.PowerOff(true)`|
|`reboot`|`Manager.Reboot(true)`|
|`logout`|`Manager.TerminateSession(id)` of the user's display session|

`true` is `interactive`: polkit may ask the user. The display session is
the `Display` of the user's `User` object (`GetUser(uid)`); when its id
is empty, the first of the user's `Sessions` that is on `seat0`, of
`Type` `wayland` or `x11`, and `Active`. The helper runs as a systemd user
service, outside any session, so it never asks `GetSessionByPID`.

Errors: `invalid` (an unknown action), `offline` (no system bus),
`notFound` (logout found no display session), `failed` (logind's error,
its message in `message`).

## Lock

`{"event": "locked", "locked": true}` reports the display session's
`LockedHint` (the session `display_session` above finds, as
`Manager.GetSession(id)` names it): once at start, then on every change,
from the session's `PropertiesChanged` sent by the owner of
`org.freedesktop.login1`. The lock screen (isla-lock) sets the hint
through `Session.SetLockedHint` once the compositor confirmed every
screen covered, and clears it as it unlocks. The island suspends only
after it (Session.qml) and keeps new notifications for later while it
holds. No command; nothing without a system bus or a display session.

## Power profile holds

Holds on power-profiles-daemon (`org.freedesktop.UPower.PowerProfiles` at
`/org/freedesktop/UPower/PowerProfiles`, system bus), for Game mode and
Keep awake.

- `{"cmd": "hold", "profile": "performance", "reason": "Game mode"}`
  calls `HoldProfile(profile, reason, "Isla")` and replies
  `{"cookie": 3}`. `profile` is `performance` or `power-saver`, else
  `invalid`; the daemon's refusal is `failed`.
- `{"cmd": "release", "cookie": 3}` calls `ReleaseProfile` and replies
  `{}`; a cookie this helper does not hold is `notFound`.
- `{"event": "released", "cookie": 3}`: the daemon released one of the
  helper's holds by itself (`ProfileReleased`, sent when someone picks a
  profile by hand, which ends every hold). Only signals from the owner of
  the daemon's name count.

Every hold lives on one system connection kept for the whole process.
The daemon drops a hold when its holder leaves the bus, so nothing is
released when stdin closes: the helper exiting ends them all.

## Resume

`{"event": "resumed"}` follows logind's `PrepareForSleep(false)` (sent only
by the owner of `org.freedesktop.login1`): the machine woke up. The
island's timers run on the monotonic clock, which stops while asleep, so
services with wall clock deadlines (Keep awake, night light) check them on
it (`IslaSystem.resumed`). No command; nothing without a system bus.

## GameMode

The helper follows gamemoded (`com.feralinteractive.GameMode` at
`/com/feralinteractive/GameMode` on the session bus) and reports the games
it optimises:

```
{"event": "gamemode", "clients": [{"pid": 123, "exe": "/usr/bin/steam"}]}
```

Once at start (an empty list while nobody owns the name), then after every
change: the name's owner appearing or leaving (`NameOwnerChanged`),
`GameRegistered` or `GameUnregistered`. The list is `ListGames()` and each
game object's `Executable` (`com.feralinteractive.GameMode.Game`); a list
equal to the last one is not repeated. It never starts gamemoded: the
signals come through match rules, and calls go only to the unique name
that owns `com.feralinteractive.GameMode` now, which D-Bus never
activates. It subscribes before its first look and polls nothing. Without
a session bus it logs to stderr and emits nothing.

## Camera

Apps that open a camera themselves (V4L2, as Chrome does without the
camera portal) never show in PipeWire, so the helper reports who holds a
video device open:

```
{"event": "camera", "holders": [{"pid": 4242, "name": "chrome", "own": false}]}
```

Once at start, then after every change. `{"id": 5, "cmd": "camera"}`
answers the last list, `{"holders": [...]}`, for a view that loads after
the start event. The reply and the events are written under one lock, so
no reply goes out after a newer event; a client that has seen any event
can drop the reply. One thread keeps an inotify watch
on the directory (`IN_CREATE`, `IN_DELETE`, `IN_MOVED_TO`, `IN_ATTRIB`, so
a camera plugged in later, or whose permissions udev sets just after it
appears, is watched too) and on each `video<N>` node in it (`IN_OPEN`,
`IN_CLOSE_WRITE`, `IN_CLOSE_NOWRITE`). It blocks in `read` until one of
those happens; a burst of events (an app probing every camera) settles
for 150 ms (at most 1 s) and is one look. Only then does it scan
`/proc/<pid>/fd` for links to a watched node, like `fuser`; nothing runs
between events. A list equal to the last one is not repeated.

- `name` is the process's `comm` (bytes that are not UTF-8, as when the
  kernel cut a character at 15 bytes, become U+FFFD), cleaned of NixOS's
  wrapper marks; the island names the app from it and cleans it for
  display. `own` is true when the island (the helper's parent) is among
  the process's parents: one of its web apps through QtWebEngine.
  Nothing else about the process is sent.
- A camera replugged as the same `video<N>` while an app still holds the
  old node gets a watch of its own: every `IN_CREATE`, `IN_MOVED_TO` and
  `IN_ATTRIB` adds the node again (the same inode keeps its watch).
- Only the user's own processes can be read, which are the apps that
  matter. PipeWire, WirePlumber and pipewire-media-session are left out:
  an app reading a camera through PipeWire is its PipeWire client, which
  the island sees with the app's own name.
- `ISLA_SYSTEM_VIDEO_DIR` names the directory (default `/dev`). Inside an
  isla-sandbox it must lie under the sandbox's directory, or nothing is
  watched: the sandbox points it at stand-in files of its own and never
  reports the machine's cameras.

## System sampler

The System glance's numbers. One thread samples the kinds the island
watches and sends them as `sample` events; with nothing watched it blocks
on its channel with no timer, no wakeups and no CPU. Nothing spawns a
process: every number comes from `/proc`, `/sys`, `statvfs` and NVML.

### Requests

```
{"id": 4, "cmd": "watch", "kinds": ["cpu", "memory"], "interval": 2000}
reply {"id": 4, "ok": true, "result": {"gpu": true, "gpuName": "NVIDIA GeForce RTX 3060 Ti", "cores": 20}}

{"id": 5, "cmd": "unwatch"}
reply {"id": 5, "ok": true, "result": {}}
```

- `watch` replaces the whole watch in place: the island sends the union of
  the kinds on screen and the shortest interval wanted (1000 while the card
  is open, 2000 for the pill row, a bubble and the hub tile). `interval` is
  milliseconds, clamped to 500..10000; missing means 2000, anything but a
  number is `invalid`.
- Kinds: `cpu`, `memory`, `disks`, `network`, `gpu`, `sensors`, `load`,
  `processes`, `processTable`. An unknown kind, an empty or non-array `kinds`: `invalid`,
  the watch unchanged.
- The reply is sent by the sampler thread once the watch is applied (NVML
  loaded if `gpu` or `processTable` is among the kinds for the first
  time). `gpu` is false
  when NVML is missing, fails to init, has no device, or
  `ISLA_SYSTEM_GPU=0`, and also while no watch has asked for either yet;
  `gpuName` is "" then. `cores` = logical CPUs (cpuN lines in /proc/stat).
- `unwatch`: sampling stops and the baselines are dropped (the smoothed
  CPU temperature stays, see `cpu.temp`).
- From idle, a watch takes its baselines at once and sends the first
  sample 500 ms later (percentages and rates need two readings), then one
  every `interval`, on a deadline schedule (no drift; a missed deadline,
  after a suspend, is skipped rather than caught up). A watch that only
  changes the interval keeps the running schedule and baselines, the next
  sample at most one new interval away. A kind newly added takes its
  baseline now, and the next sample comes 500 ms later, never on an older
  deadline a few ms away (a rate over a few ms is a spike).
- stdin closing ends the process; the sampler thread needs no shutdown.

### Samples

One per tick, with only the watched kinds' fields:

```
{"event": "sample", "interval": 1000,
 "cpu": {"usage": 13.2, "cores": [12.0, 8.5, ...], "mhz": 4210, "temp": 54.3},
 "memory": {"used": 21045000000, "total": 33300000000, "swapUsed": 0, "swapTotal": 8589934592},
 "disks": [{"mount": "/", "used": 442381631488, "total": 999653638144}],
 "network": {"iface": "enp4s0", "rx": 987654.0, "tx": 51234.0, "hidden": 17},
 "gpu": {"usage": 56, "temp": 61, "memUsed": 3328000000, "memTotal": 8589934592, "power": 118.4,
         "powerLimit": 200.0, "clock": 1905, "fan": 42},
 "sensors": {"nvme": 41.0},
 "fans": [{"name": "fan1", "rpm": 1180}],
 "load": {"one": 1.2, "five": 0.9, "fifteen": 0.7, "uptime": 274380},
 "processes": [{"name": "chrome", "cpu": 9.4, "memory": 3435973836}],
 "processTable": [{"name": "blender", "pids": 1, "cpu": 9.4, "memory": 4402341478,
                   "gpu": 56.0, "gpuMemory": 1717986918}]}
```

Units: bytes, bytes per second, degrees Celsius, MHz, watts, seconds;
percentages 0..100. Floats rounded to one decimal.

- `cpu.usage`: busy share of all CPUs since the last sample, from
  `/proc/stat` (busy = total - idle - iowait; the guest fields are already
  in user and nice and are not counted twice). `cores`: the same per cpuN,
  in order. `mhz`: mean of `/sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq`
  (kHz) over the CPUs that have it, as an integer MHz; null when none.
  `temp`: every coretemp hwmon, the mean of every `temp*_input` whose
  `temp*_label` starts with `Core`, smoothed with host config's
  `cpu-temp-avg` EMA (`ema += (avg - ema) / 5` each second) scaled to the
  sample spacing as `ema += (avg - ema) * (1 - 0.8^dt_seconds)`, seeded
  with the helper's first reading. It survives `unwatch`: a short gap
  stays smooth, and after a long one the weight makes the first reading
  close to raw (the price of sampling nothing while nothing watches);
  null without coretemp.
- `memory`: `/proc/meminfo`; used = MemTotal - MemAvailable; swapUsed =
  SwapTotal - SwapFree.
- `disks`: real mounts from `/proc/self/mountinfo`: filesystem type in
  ext2, ext3, ext4, btrfs, xfs, f2fs, zfs, bcachefs, jfs, ntfs3, exfat; not
  under `/boot`, `/efi` or removable media's `/run/media` and `/media`
  (`statvfs` would wake a sleeping USB disk and stall the samples); one
  per device (`major:minor`), the shortest
  mount point kept (a bind mount like `/nix/store` of the root's device
  goes). `/` first, then by total size, largest first; at most 4. `statvfs`
  each sample: total = f_blocks * f_frsize, used = (f_blocks - f_bfree) *
  f_frsize. The mount list is re-read at most every 15 s. `[]` when none.
- `network`: `/proc/net/dev`, skipping `lo`, bridges
  (`/sys/class/net/X/bridge`), `veth*` and tun/tap
  (`/sys/class/net/X/tun_flags`), classified again only when the set of
  names changes. `rx`, `tx`: summed over the kept interfaces, per second
  over the real time between the two readings; an interface whose counter
  went backwards counts 0 that time. `iface`: the kept interface that moved
  the most bytes this interval, else the one with the most bytes in total;
  "" when none is kept. `hidden`: how many were skipped, `lo` not counted.
- `gpu`: NVML through `dlopen` (`/run/opengl-driver/lib/libnvidia-ml.so.1`,
  then `libnvidia-ml.so.1`). Every function is resolved before
  `nvmlInit_v2`; init once, device 0, kept loaded. A library missing a
  required function is closed uninitialised, and a failure after init calls
  `nvmlShutdown` and closes it; the answer is kept for the helper's life.
  Each sample: utilization (`usage`), temperature, memory info and power
  usage (mW / 1000); a failing call makes its fields null. `gpu` is null
  when NVML is unavailable or hidden. Optional functions, their field null
  when missing or failing: `powerLimit` (W, the enforced limit, else the
  management limit), `clock` (graphics clock, MHz), `fan` (0..100).
- `sensors.nvme`: the highest `temp1_input` among hwmons named `nvme`;
  null when none.
- `fans` (kind `sensors`, beside `sensors`): every hwmon `fanN_input`
  above 0, in hwmon then fan order, as `{"name", "rpm"}`; the name is
  `fanN_label`, else `fanN`. `[]` when none turns.
- `load`: `/proc/loadavg` (first three) and `/proc/uptime` (whole seconds).
- `processes`: from `/proc/[0-9]*/stat`, refreshed at most every 2 s
  whatever the interval and present only in the samples where it was
  refreshed; the first comes at least 1 s after its baseline (the second
  sample at 1 s). Kernel threads
  (PF_KTHREAD) skipped. Grouped by name: the `comm` field (between the
  first `(` and the last `)`), a leading `.` dropped, and a trailing
  `-wrapped` dropped, or the 15 character cut of it (any non-empty prefix of
  `-wrapped` ending a 15 character comm). `cpu`: the group's utime + stime
  delta over the total jiffies delta of `/proc/stat`'s cpu line in the same
  window, times 100, so the groups sum to about `cpu.usage`; a process (its
  pid and start time, so a reused pid is a new one) counts from its second
  refresh. `memory`: summed RSS. Top 5
  by cpu, then memory; ties by name.
- `processTable`: the same `/proc` pass, schedule, grouping and `cpu` and
  `memory` as `processes`, plus `pids` (processes in the group), `gpu` and
  `gpuMemory`. At most 30 programs: one in turn from the heaviest by `cpu`,
  by `memory`, by `gpu` (above 0) and by `gpuMemory` until 30, listed by
  cpu, then memory, then name. `gpuMemory`: bytes of the pids in
  `nvmlDeviceGetGraphicsRunningProcesses_v3` and
  `nvmlDeviceGetComputeRunningProcesses_v3` (a pid in both counts once).
  `gpu`: each pid's mean `smUtil` over the
  `nvmlDeviceGetProcessUtilization` samples since the last refresh, summed
  over the group, at most 100; 0 for a pid with memory and no sample. Both
  null for a program that does not use the GPU, and for all without NVML or
  with `ISLA_SYSTEM_GPU=0`; `gpu` is null when the card does not answer
  utilization.

The fixed files (`/proc/stat`, `/proc/meminfo`, `/proc/net/dev`,
`/proc/loadavg`, `/proc/uptime`, the hwmon and cpufreq inputs) are opened
once and re-read in place (fans too); only `/proc/<pid>/stat` is opened
each refresh.

### Fake mode

`ISLA_SYSTEM_FAKE=1`: every kind comes from a synthetic machine whose
numbers move a little each sample (a deterministic wave), and the host is
never read: CPU about 13% of 20 cores at 4200 MHz and 54 degrees; GPU
"NVIDIA GeForce RTX 3060 Ti" at 56%, 61 degrees, 3.1 of 8 GiB, 118 of
200 W, about 1800 MHz, fan about 42%;
memory 19.6 of 31 GiB, swap 0 of 8 GiB; disks `/` 412 of 931 GiB and `/home`
1.3 of 1.8 TiB (the card reads GB and TB); network `enp6s0` about 7.9 Mb/s down and 0.4 Mb/s up, 14
hidden; NVMe 41 degrees; load 1.2, 0.9, 0.7, up 3 days 4 h; processes
chrome, slack, zed and spotify; `processTable` 12 programs, on the CPU,
the GPU or both; fans `fan1` about 1180 and `fan2` about 860 rpm. The
timing is the real one.
`ISLA_SYSTEM_GPU=0` hides the GPU in either mode (reply `gpu` false, `gpu`
null in samples).

## Tailscale

tailscaled's LocalAPI on its Unix socket: `ISLA_TAILSCALE_SOCKET`, else
`/var/run/tailscale/tailscaled.sock`. Plain HTTP/1.0 with
`Host: local-tailscaled.sock` and `Connection: close`, so the server never
chunks: it sends the body and closes. `GET /localapi/v0/status` and
`GET /localapi/v0/prefs` answer any local user; `PATCH /localapi/v0/prefs`
needs root or tailscaled's operator user, others get HTTP 403. Request
sockets have 5 s read and write timeouts.

**Sandbox fence:** inside an isla-sandbox (`ISLA_SANDBOX_OWNED` set) only
an `ISLA_TAILSCALE_SOCKET` under the sandbox's directory is used (the same
path check as the system bus); without one Tailscale is absent, never the
machine's socket.

### Requests

```
{"id": 1, "cmd": "tailscaleProbe"}                   reply {"present": true}
{"id": 2, "cmd": "tailscaleWatch"}                   reply {}
{"id": 3, "cmd": "tailscaleUnwatch"}                 reply {}
{"id": 4, "cmd": "tailscaleSet", "running": false}   reply {}
{"id": 5, "cmd": "tailscaleSet", "exitNode": "nXYZ"} reply {}
```

- `tailscaleProbe`: whether the socket path is a socket now (a stat, no
  connection); false when absent or fenced.
- `tailscaleWatch`: `offline` when there is no socket; otherwise starts
  the watch unless it runs (idempotent) and replies at once.
- `tailscaleUnwatch`: stops the watch; the last event sent is forgotten,
  so the next watch sends its first event again.
- `tailscaleSet`: exactly one of `running` (a bool) or `exitNode` (a
  string, the peer's `id`; "" turns the exit node off), else `invalid`.
  `running` sends `{"WantRunning": b, "WantRunningSet": true}`, `exitNode`
  sends `{"ExitNodeID": id, "ExitNodeIDSet": true, "ExitNodeIP": "",
  "ExitNodeIPSet": true}`, on its own thread. HTTP 200 replies `{}`; 403 is
  `denied` (tailscaled's first line in `message`); no socket or no daemon
  is `offline`; any other status or I/O error is `failed`.

### The watch

While watched, one thread holds `GET /localapi/v0/watch-ipn-bus?mask=274`
(NotifyInitialState, NotifyNoPrivateKeys, NotifyRateLimit), which sends one
`ipn.Notify` JSON object per line, forever. Lines are counted, never kept.
The stream connecting and each read holding a line wake a refresher thread,
which waits 150 ms, drains its wakes (a burst is one look), then reads
`/status` and `/prefs` and sends the `tailscale` event when it differs from
the last one sent.

- The stream ending (EOF, an error, tailscaled restarting) sends
  `{"event": "tailscale", "state": "unavailable"}` (unless that was the
  last), then, while still watched, reconnects after 1, 2, 4, 8, 16, 30,
  30... s, back to 1 after a stream that delivered a line. The wait is on a
  stop channel, so unwatch ends it at once.
- `tailscaleUnwatch` shuts the stream socket down (the blocked read
  returns) and drops the stop channel; both threads exit. A generation
  checked under the same lock as the last event makes a stale session's
  late look impossible. At rest no thread wakes and no socket is open.

### The event

```
{"event": "tailscale", "state": "running", "tailnet": "example.ts.net",
 "self": {"name": "desktop", "ip": "100.101.102.103"},
 "operator": false,
 "exitNode": {"id": "nABC123CNTRL", "name": "homelab"},
 "peers": [{"id": "n123", "name": "atlas", "os": "linux", "ip": "100.64.0.2",
            "online": true, "exitNode": false, "exitNodeOption": true}]}
```

- `state` from Status.BackendState: Running `running`, Stopped `stopped`,
  NeedsLogin `needsLogin`, NeedsMachineAuth `needsMachineAuth`,
  InUseOtherUser `otherUser`, anything else (Starting, NoState) `starting`.
  `unavailable` (no daemon) carries no other field.
- `tailnet`: CurrentTailnet.Name, "" when null.
- `self`: Self's name and first TailscaleIPs entry.
- `name` (self and peers): the first label of DNSName (trailing dot
  dropped), else HostName; control characters removed; at most 64
  characters. `ip`: the first of TailscaleIPs, "" when none. `os`: OS as
  given, at most 32 characters. `id`: the peer's ID (the StableNodeID
  `exitNode` takes).
- `exitNode`: the peer with `ExitNode: true` as `{id, name}`, else null.
- `peers`: every Peer entry, online first, then by name case-insensitively,
  then id; at most 100.
- `operator`: the helper runs as uid 0, or Prefs.OperatorUser is the
  user's name (`USER`, else the password database's name for the uid).

## Wallhaven

The Wallhaven browser: searches through wallhaven.cc's API, thumbnails
into a cache, full wallpapers into a folder, all through `curl` (from
PATH, as an argv, never a shell), and the API key in the user's keyring
through `secret-tool`. Nothing runs until a request; at rest no thread or
process is left.

**Sandbox fence:** outside an isla-sandbox `ISLA_WALLHAVEN_SOCKET` is
ignored and the real site is used. Inside one (`ISLA_SANDBOX_OWNED` set)
only an `ISLA_WALLHAVEN_SOCKET` under the sandbox's directory is used (the
fake site, `sandbox/fakes/wallhaven.py`, through `curl --unix-socket`);
without one every network command answers `offline`, never the real
site. `ISLA_SECRET_TOOL` replaces `secret-tool` only inside a sandbox (the
fake keyring, `tools/wallhaven/fake-secret-tool.sh`).

### Requests

```
{"id": 1, "cmd": "wallhavenSearch", "q": "ocean", "sorting": "toplist", "order": "desc",
 "categories": "111", "purity": "100", "atleast": "2560x1440", "resolutions": "",
 "ratios": "", "topRange": "1M", "seed": "", "page": 1}
    reply {"items": [{"id": "xekg7z", "width": 3840, "height": 2160, "purity": "sfw",
            "category": "anime", "size": 14454271, "type": "image/png"}],
           "page": 1, "lastPage": 2, "total": 37, "seed": "", "keyed": false}
{"id": 2, "cmd": "wallhavenThumb", "wallpaper": "xekg7z"}
    reply {"path": "/home/u/.cache/isla/wallhaven/xekg7z.jpg"}
{"id": 3, "cmd": "wallhavenCancel"}                  reply {}
{"id": 3, "cmd": "wallhavenCancel", "wallpaper": "xekg7z"}    reply {}
{"id": 4, "cmd": "wallhavenDownload", "wallpaper": "xekg7z", "dir": "/home/u/Pictures/wallpapers"}
    reply {"path": "/home/u/Pictures/wallpapers/wallhaven-xekg7z.png", "existed": false}
{"id": 5, "cmd": "wallhavenKey", "key": "AbC..."}    reply {"stored": true}
{"id": 6, "cmd": "wallhavenKeyring"}                 reply {"keyring": true, "keyed": false}
```

Error codes: `invalid` (bad arguments), `offline` (fenced, or curl could
not resolve or connect: exits 6, 7), `timeout` (curl exit 28, a stalled
download), `tooLarge` (curl exit 63, or over the cap after the fact),
`notImage` (the content type or the magic bytes are not an image), `key`
(HTTP 401: the key was refused), `busy` (HTTP 429, or a download of that
wallpaper already running), `unknownId` (the id came from no search of
this process), `keyring` (secret-tool missing or failed on store or
clear), `cancelled` (a queued thumb dropped by `wallhavenCancel`),
`failed` (anything else; the HTTP status or curl's exit in `message`).

- `wallhavenSearch`, on its own thread. Absent (or "") string arguments
  take the defaults: sorting `date_added`, order `desc`, categories `111`,
  purity `100`, page 1. `sorting` in relevance, random, date_added, views,
  favorites, toplist, hot; `order` desc or asc; `categories` and `purity`
  three 0/1 digits, not `000`; `atleast` `WxH` (2 to 5 digits each);
  `resolutions` a comma list of `WxH`; `ratios` a comma list of
  `landscape`, `portrait` or `WxH` (1 or 2 digits); `topRange` one of 1d,
  3d, 1w, 1M, 3M, 6M, 1y; `seed` 6 letters or digits; `page` 1 to 9999; `q`
  at most 200 characters. Anything else is `invalid`. The query sent: `q`
  percent-encoded (RFC 3986 unreserved characters kept), purity with the
  NSFW bit (the third) cleared without a key (`100` if that leaves
  `000`), `resolutions` or else `atleast` (never both), `topRange` only
  with toplist, `seed` only with random. HTTP 401 is `key`, 429 `busy`,
  any other non-200 or a reply that is not `application/json` `failed`.
  The reply: `items` from `data` (an entry whose id is not
  `[a-z0-9]{1,16}` or whose `path` or `thumbs.large` fails the URL rule
  is skipped; width and height from `dimension_x`/`dimension_y`, size
  from `file_size`, type from `file_type`), `page`, `lastPage`, `total`
  from `meta.current_page`, `last_page`, `total`, `seed` from
  `meta.seed` ("" for null), and `keyed`: whether a key was found. The
  process keeps each item's thumb and full URLs by id, across searches (an
  id always has the same URLs, so two searches finishing out of order
  both stay resolvable); past 5000 ids the ones seen longest ago go.
- `wallhavenThumb`: a cached thumb (`<id>.jpg`, `.png` or `.webp`) replies
  at once and its mtime is bumped (the cache is an LRU by mtime);
  otherwise the id must come from a search (`unknownId`) and the fetch is
  queued. The queue is FIFO, served by at most four worker threads,
  spawned on demand and gone when it is empty. A second request for an id
  queued or being fetched is answered by the same fetch.
- `wallhavenCancel`: fails every queued (not yet running) thumb with
  `cancelled`, or with `wallpaper` only that id's (a tile scrolled away
  before its thumb was fetched); running fetches finish.
- `wallhavenDownload`, on its own thread: `dir` absolute, without a `..`
  part, and inside a sandbox under the sandbox's directory (else
  `invalid`), created when missing. An existing
  `wallhaven-<id>.{jpg,png,webp}` there replies `existed: true` without
  fetching. Else the image downloads to `dir/.wallhaven-<id>.part` (hidden,
  so the wallpaper folder's lister skips it), is checked and renamed to
  `wallhaven-<id>.<ext>`; the part file is removed on every failure. One
  download per wallpaper at a time (`busy`).
- `wallhavenKey`, on its own thread: "" runs `secret-tool clear service
  isla-wallhaven` (reply `stored: false`); else the key must be 8 to 128
  letters or digits (`invalid`) and goes to `secret-tool store --label
  "Isla: Wallhaven API key" service isla-wallhaven` on stdin, without a
  newline (reply `stored: true`). A failure is `keyring`.
- `wallhavenKeyring`, on its own thread: runs `secret-tool lookup service
  isla-wallhaven` and never replies with the key. `keyed`: it printed a
  valid key. secret-tool exits 1 both when nothing is stored and when no
  Secret Service runs; only the second writes to stderr, so a failure
  with anything on stderr (or no secret-tool at all) is `keyring: false`.
  stderr's words are dropped, never logged.

### The key

Every search looks it up (`secret-tool lookup service isla-wallhaven`,
stdout trimmed; killed after 20 s; a failure or an empty answer is no
key). Only a key of 8 to 128 letters or digits is used. It reaches curl
on curl's stdin (`--config -`, `header = "X-API-Key: KEY"`; stdin is empty
without one), only for searches and only when the URL is the API
(`<scheme>://wallhaven.cc/api/`; any other URL drops it): never in an
argv, a log line or a file.
Logs carry error codes, messages and URLs without queries only.

### Network

The real site is `https://wallhaven.cc/api/v1/search?...`, and thumb and
full URLs must be `https://` with host `wallhaven.cc` or `*.wallhaven.cc`,
no userinfo, no port, a path, printable ASCII without curl's glob
characters (the URL rule); curl gets `--proto =https`. With the fake socket
the same holds with `http://` (`--unix-socket PATH`, `--proto =http`).
Redirects are never followed (no `--location`): a 3xx from the API or an
image host is `failed` ("HTTP 302"), so every request, and the key, stays
on the host the URL rule allowed. Every transfer: `--disable` first (the
user's curlrc is never read), then `--silent --show-error --user-agent
isla-wallhaven --config - --retry 2 --retry-max-time 40` (curl's own
backoff, for timeouts, 408, 429 and 5xx), `--proto-redir =https` and `--write-out
"%{http_code} %{content_type}"`, the body into a file (a retry truncates a
file, but would append to a pipe).

| Transfer | Limits | Checks |
|---|---|---|
| Search | `--connect-timeout 10 --max-time 15 --max-filesize 2097152`; body into `search-N.part` in the cache, read and removed | 200, `application/json` |
| Thumb | the same; into `<id>.part` in the cache | 200, `image/jpeg`, `png` or `webp`, magic bytes |
| Full | `--connect-timeout 15 --speed-limit 1024 --speed-time 15 --max-time 600 --max-filesize 52428800` | as the thumb, and at most 50 MiB on disk (chunked replies carry no Content-Length) |

Magic bytes: JPEG `FF D8 FF`, PNG `89 50 4E 47 0D 0A 1A 0A`, WEBP `RIFF`,
4 bytes, `WEBP`; they pick the file's extension (`.jpg`, `.png`, `.webp`),
whatever the URL says.

### Files

- The thumb cache: `$XDG_CACHE_HOME/isla/wallhaven/` (else
  `$HOME/.cache/isla/wallhaven/`), mode 0700, `<id>.<ext>` written as
  `<id>.part` and renamed. Inside a sandbox only a cache under the
  sandbox's directory is used (without one, thumbs and searches fail).
- Eviction, when the last thumb worker exits and at each page-1 search:
  `.part` files older than an hour go; past 64 MiB the oldest thumbs (by
  mtime) go until at most 48 MiB is left.

## Workshop

Wallpaper Engine's (appid 431960) Steam Workshop: searches through the
Steam Web API with the user's own key, previews into a cache, both through
`curl` (from PATH, as an argv, never a shell), the key in the user's
keyring through `secret-tool`, and the items Steam already downloaded. Isla
never logs in to Steam, never runs steamcmd or Wallpaper Engine. Nothing
runs until a request; at rest no thread or process is left.

**Sandbox fence:** outside an isla-sandbox `ISLA_STEAM_SOCKET` and
`ISLA_STEAM_ROOT` are ignored: the real hosts and
`$HOME/.local/share/Steam` are used. Inside one (`ISLA_SANDBOX_OWNED`
set) only an `ISLA_STEAM_SOCKET` under the sandbox's directory is used
(the fake Steam, `sandbox/fakes/steam/`, through `curl --unix-socket`),
else every network command answers `offline`; and only an
`ISLA_STEAM_ROOT` under it, else `workshopLibrary` answers `steam: false`
(never the machine's Steam). A library the vdf lists outside the sandbox's
directory is `unreadable` and never opened. `ISLA_SECRET_TOOL` as for
Wallhaven.

### Requests

```
{"id": 1, "cmd": "workshopSearch", "q": "rain", "sort": "trend", "page": 1}
    reply {"items": [{"id": "2183485629", "title": "Rainy window",
            "tags": ["Video", "Everyone", "Nature"], "subscriptions": 182334,
            "size": 48211223, "preview": true}],
           "page": 1, "lastPage": 9, "total": 204, "keyed": true}
{"id": 2, "cmd": "workshopThumb", "item": "2183485629"}
    reply {"path": "/home/u/.cache/isla/workshop/2183485629.jpg"}
{"id": 3, "cmd": "workshopCancel"}                        reply {}
{"id": 3, "cmd": "workshopCancel", "item": "2183485629"}  reply {}
{"id": 4, "cmd": "workshopKey", "key": "0123456789ABCDEF0123456789ABCDEF"}
    reply {"stored": true}
{"id": 5, "cmd": "workshopKeyring"}                       reply {"keyring": true, "keyed": false}
{"id": 6, "cmd": "workshopLibrary"}                       reply: Library below
{"id": 7, "cmd": "workshopWatch", "on": true}             reply {"watching": true}
    then, after each settled change: {"event": "workshopChanged"}
```

Error codes: Wallhaven's (`invalid`, `offline`, `timeout`, `tooLarge`,
`notImage`, `busy` for HTTP 429, `unknownId`, `keyring`, `cancelled`,
`failed`), with `key` for HTTP 401 or 403 (Steam answers 403 for a bad
key), plus `noKey`: a search with no valid key stored (the shell shows the
key form).

- `workshopSearch`, on its own thread. `q` at most 200 characters
  (default ""), `sort` one of `trend` (the default; Steam's `query_type=3`
  with `days=7`), `popular` (`query_type=9`, total unique subscriptions),
  `recent` (`query_type=1`, publication date), `page` 1 to 400 (default
  1); anything else is `invalid`. 24 items per page. HTTP 401 and 403 are
  `key`, 429 `busy`, any other non-200 or a reply that is not
  `application/json` `failed`. From `response.publishedfiledetails` an
  item is dropped when its `result` is not 1, `banned` is true,
  `consumer_appid` is not 431960, `publishedfileid` is not 1 to 20 digits,
  or its tags lack `Video` or `Everyone` or hold any of `Scene`, `Web`,
  `Application`, `Questionable`, `Mature` (even if the API ignored the
  filter). `title` without control or bidi characters, at most 120
  characters (else the id); `tags` the `tag` names, at most 16 of 40
  characters; `size` from `file_size` (a string); `preview`: whether
  `preview_url` passes the CDN rule. `total` from `response.total` (0
  without results, when Steam sends no array), `lastPage` =
  ceil(total / 24) between 1 and 400. The process keeps each item's
  preview URL by id across searches, past 5000 ids the ones seen longest
  ago go.
- `workshopThumb`: `item` 1 to 20 digits (`invalid`). A cached preview
  (`<id>.jpg`, `.png`, `.gif` or `.webp`) replies at once and its mtime is
  bumped; otherwise the id must have a preview from a search (`unknownId`)
  and the fetch is queued on Wallhaven's kind of queue (FIFO, at most four
  workers spawned on demand, one fetch answering every request for an id).
  Checks: HTTP 200, content type `image/jpeg`, `png`, `gif` or `webp`, at
  most 2 MiB, magic bytes (JPEG `FF D8 FF`, PNG, `GIF87a` or `GIF89a`,
  WEBP), and the dimensions in the header (PNG IHDR, GIF logical screen,
  the first JPEG SOFn, WEBP `VP8 `, `VP8L` or `VP8X`) at most 2048x2048
  (`tooLarge`); a header without dimensions is `notImage`.
- `workshopCancel`: as `wallhavenCancel`, with `item`.
- `workshopKey`, on its own thread: "" runs `secret-tool clear service
  isla-steam` (reply `stored: false`); else the key must be 32
  hexadecimal digits (`invalid`) and goes to `secret-tool store --label
  "Isla: Steam Web API key" service isla-steam` on stdin, without a
  newline. A failure is `keyring`.
- `workshopKeyring`, on its own thread: as `wallhavenKeyring`, for
  `service isla-steam` and a 32 hex digit key.
- `workshopLibrary`, on its own thread: Library below.
- `workshopWatch`: `on` (a boolean, else `invalid`) true starts the
  library watch (again, if one runs, with the watch set as it is now),
  false stops it; `watching: false` without a Steam root. See Watch below.

### The key

Every search looks it up (`secret-tool lookup service isla-steam`, as for
Wallhaven); without a valid one the search is `noKey` and nothing is
sent. The Steam Web API takes the key only as a query parameter, so the
whole URL goes to curl on its stdin (`--config -`, one line
`url = "..."`), never in argv; the key is only ever put in a URL whose
host is `api.steampowered.com`, and the transfer refuses any URL that is
neither the API's nor a CDN's. No log line, error message or file holds
the key or a URL's query: logs carry error codes and messages only.

### Network

The search: `GET <scheme>://api.steampowered.com/IPublishedFileService/QueryFiles/v1/?key=KEY&query_type=Q&page=P&numperpage=24&appid=431960&creator_appid=431960&requiredtags%5B0%5D=Video&requiredtags%5B1%5D=Everyone&match_all_tags=true&excludedtags%5B0%5D=Scene&excludedtags%5B1%5D=Web&excludedtags%5B2%5D=Application&excludedtags%5B3%5D=Questionable&excludedtags%5B4%5D=Mature&return_tags=true&search_text=Q[&days=7]`,
`search_text` percent-encoded (RFC 3986 unreserved characters kept) and
the brackets as `%5B` `%5D`, so curl never globs. Previews (the CDN
rule): `https://` with host `images.steamusercontent.com` or
`steamuserimages-a.akamaihd.net`, no userinfo, no port, a path, printable
ASCII without curl's glob characters, `"` or `\`. curl gets `--proto
=https`; with the fake socket the same holds with `http://`
(`--unix-socket PATH`, `--proto =http`). Redirects are never followed (no
`--location`): a 3xx is `failed`. Every transfer: `--disable` first (the
user's curlrc is never read: a `trace` there would write the key to disk,
`location` follow redirects, `insecure` drop TLS checks), then `--silent
--show-error --user-agent isla-workshop --config - --retry 2
--retry-max-time 40 --connect-timeout 10 --max-time 15 --max-filesize
2097152 --proto =https --proto-redir =https`, `--write-out
"%{http_code} %{content_type}"` and the body into a file (`search-N.part`
in the cache, read and removed; `<id>.part`, renamed to `<id>.<ext>`
after the checks, removed on any failure).

### Files

- The preview cache: `$XDG_CACHE_HOME/isla/workshop/` (else
  `$HOME/.cache/isla/workshop/`), mode 0700, evicted like Wallhaven's
  (stale `.part` files; past 64 MiB the oldest go down to 48 MiB) when
  the last worker exits and at each page-1 search. Inside a sandbox only
  a cache under the sandbox's directory.

### Library

`<root>/steamapps/libraryfolders.vdf`, Valve's KeyValues text, at most
1 MiB: quoted and unquoted tokens, `{}` nesting at most 16 deep, `//`
comments, the escapes `\\ \" \n \t` (another `\x` kept as is). Missing,
too large or malformed: `steam: false`. The libraries are the numbered
children of `libraryfolders` (any case): the modern
`"0" { "path" "/abs" "apps" { "431960" "123" ... } }`, or the old
`"1" "/abs"` (the root itself then comes first, and `we` is whether
`steamapps/appmanifest_431960.acf` exists). A path must be absolute
without `.` or `..` parts (others are skipped); duplicates are dropped.

```
{"steam": true, "installed": true,
 "libraries": [{"path": "/run/media/u/SDDA/SteamLibrary", "state": "ok", "we": true}],
 "items": [{"id": "2183485629", "title": "Rainy window", "type": "video", "tags": ["Nature"],
            "rating": "Everyone", "library": "/run/media/u/SDDA/SteamLibrary", "file": "rain.mp4",
            "size": 48211223,
            "path": "/run/media/u/SDDA/SteamLibrary/steamapps/workshop/content/431960/./2183485629/rain.mp4",
            "playable": true, "reason": "", "search": "rainy window video nature"}],
 "truncated": false, "stamp": "6f3a9c0e12d4b857"}
```

- `installed`: some library's `apps` lists 431960 (its `we`).
- `state`: `ok`; `unmounted` (the path does not exist: removable media
  not mounted); `unreadable` (it exists but cannot be listed, or, inside
  a sandbox, lies outside the sandbox's directory).
- `items`: in each `ok` library's content dir, every directory (or
  symlink, reported as `link`) named 1 to 20 digits, the first 2000 in id
  order (`truncated` past them); other names and plain files are skipped.
  One entry per id: an item Steam holds in two libraries is listed once,
  its playable copy if one plays, else the first library's. Sent sorted
  as the picker shows them: playable first, each part by title (case
  folded), ties in library and id order. `search`: the title, type and
  tags in lower case, the words the picker's search matches.
- `stamp`: 16 hex digits hashing the whole `items` list, so the shell
  compares one string to know whether anything changed.
- The item dir is opened with `openat(content, id, O_DIRECTORY|O_NOFOLLOW)`
  and `project.json` with `openat(item, "project.json",
  O_RDONLY|O_NOFOLLOW|O_NONBLOCK)` (a FIFO never blocks), which must be a
  regular file; at most 64 KiB + 1 bytes are read. Used: `type`
  (lowercased), `file`, `title`, `tags` (strings), `contentrating`
  (`rating`). Title, tags and rating lose control and bidi characters;
  the title is at most 120 characters (else the id), at most 16 tags of
  40 characters.
- A `video` item's `file` must be a relative path of plain parts (none
  empty, `.` or `..`, no leading `/`, no backslash, no control
  character); every directory part is opened with `O_NOFOLLOW` from the
  previous part's fd (the item's first), the last with
  `O_NOFOLLOW|O_NONBLOCK`: a regular file named `.mp4`, `.webm` or `.mkv`
  (any case), at most 1 GiB. Then `playable: true`, `size` its size and
  `path` `<content dir>/./<id>/<file>`: the `/./` marks the boundary
  after which the shell's native opener resolves with
  `openat2(RESOLVE_BENEATH|RESOLVE_NO_SYMLINKS)` from the content dir, so
  the file stays inside the item even if the tree changes after the
  listing.
- Else `playable: false`, `path` "", `size` 0 and `reason`: `scene`,
  `web`, `application` (that type), `type` (missing or another type),
  `noProject` (no project.json), `projectTooLarge` (over 64 KiB),
  `badJson` (not a JSON object, or project.json not a regular file),
  `badFile` (no string `file`, or absolute, `..`, backslash, control
  characters), `link` (the item dir, project.json or a part of `file` is a
  symlink), `missingFile`, `notVideo` (not a regular file, or not mp4,
  webm or mkv), `tooLarge` (over 1 GiB). `file` is set once it passed the
  plain-path rule.

### Watch

While on, one thread blocks in `poll` on an inotify fd, the mount table
(`/proc/self/mountinfo`, `POLLPRI`) when some library holds Wallpaper
Engine, and its stop pipe; nothing runs between changes. The watch set,
each folder with the names in it that count: `<root>/steamapps` for
`libraryfolders.vdf` and `appmanifest_431960.acf` only (Steam rewrites
other games' manifests on any download); every `ok` library's content
dir, then all their item dirs, then each next level of real subfolders
down to three (breadth first across libraries, so the budget keeps every
library's items; symlinks never followed: `IN_DONT_FOLLOW`, and
`file_type` never follows), any name; for a Wallpaper Engine library
whose content dir is missing (nothing subscribed yet) or whose drive is
not mounted, the nearest folder that exists on the way (`steamapps`, the
library, or the drive's parent such as `/run/media/u`), for the one name
on the way only. At most 4096 folders; inside a sandbox only folders
under its directory. Events: create, delete, move in or out, close after
writing, the folder itself deleted, moved or unmounted. A change is
settled (0.8 s without another, at most 5 s). A burst of mount table
changes alone (Docker mounts overlays all the time) counts only when it
moved a Wallpaper Engine library's state (`ok`, `unmounted`,
`unreadable`): else it is dropped and the round kept. Else the old
round's watches go first, the watch set is walked again (the stop pipe
checked between folders), armed, and only then `workshopChanged` is
sent, so a change while the shell lists again is never missed. Stopping
writes to the pipe and returns at once, never waiting for the thread
(which may be walking a slow drive): the thread ends at its next poll or
between two folders, and sends nothing after it.

## Games

Settings > Games: one frame rate limit for every Steam game, per game
exceptions, and MangoHud's in-game overlay. MangoHud (0.8.4) does the
work: the host sets `MANGOHUD=1` in Steam's environment, so every game
loads its Vulkan layer; the helper only writes MangoHud's config files.
MangoHud reads only the most specific file it finds, no merging
(`wine-<exe>.conf` for a Wine game, `<exe>.conf` for a native one, beats
`MangoHud.conf`), so every file carries the whole overlay plus its own
limit; it watches the file it uses with inotify, so a change reaches a
running game live. Nothing runs until a request; at rest no thread is
left.

**Sandbox fence:** the config home is `$XDG_CONFIG_HOME`, else
`$HOME/.config`; inside an isla-sandbox only one under the sandbox's
directory (the sandbox sets its own), else `gamesSettings` and `gamesSet`
answer `failed`. The Steam root is the Workshop's (`ISLA_STEAM_ROOT`
only inside a sandbox, under it; else `gamesLibrary` answers `steam:
false`). Running games: outside a sandbox `/proc`; inside one never the
machine's processes, only the JSON file `ISLA_GAMES_RUNNING` names under
the sandbox's directory (a list of R below, re-read every 2 s while
watched; `sandbox/fakes/steam/games.py`), else `gamesWatch` answers
`watching: false` and sends no event.

### Requests

```
{"id": 1, "cmd": "gamesSettings"}            reply {"settings": S}
{"id": 2, "cmd": "gamesSet", "settings": S}
    reply {"settings": S, "files": ["MangoHud.conf", "wine-Cities2.conf"],
           "removed": ["wine-Old.conf"], "backedUp": ["MangoHud.conf.bak"]}
    error invalid (the message names the field) | failed
{"id": 3, "cmd": "gamesLibrary"}             reply {"steam": true, "games": [G], "truncated": false}
{"id": 4, "cmd": "gamesWatch", "on": true}   reply {"watching": true}
    then at once and after every change: {"event": "gamesRunning", "games": [R]}
{"id": 5, "cmd": "gamesWatch", "on": false}  reply {"watching": false}
```

Each request runs on its own thread; `gamesSet`s are applied one at a
time, in the order they came.

### Settings

`$XDG_CONFIG_HOME/isla/games.json` (else `~/.config/isla/games.json`),
the helper's own:

```
S = {"limit": 60, "method": "early",
     "overlay": {"shown": true, "preset": "detailed", "position": "top-left"},
     "exceptions": [{"appid": "949230", "name": "Cities: Skylines II",
                     "exe": "Cities2", "wine": true, "limit": 0}]}
```

- `limit`: an integer 0 to 1000, 0 = no limit. `method`: `early`
  (smoother frametimes) or `late` (lower latency).
- `overlay.shown`: false writes `no_display` (the limiter still works;
  Right Shift+F12 shows it). `overlay.preset`: `fps`, `compact` or
  `detailed`. `overlay.position`: `top-left`, `top-right`, `bottom-left`
  or `bottom-right`.
- `exceptions`: at most 64. `appid`: 1 to 20 digits, or "" (not a Steam
  game). `name`: 1 to 120 characters, no control or bidirectional
  characters. `exe`: 1 to 64 characters, no `/`, `\` or control
  character, not starting with `.`; for `wine: true` without `.exe`
  (MangoHud's `Cities2.exe` is `wine-Cities2.conf`). `limit`: 0 to 1000,
  0 = no limit. No two exceptions may write the same file (so unique by
  `exe` and `wine`), and none `MangoHud.conf` (a native exe `MangoHud`).
- `gamesSet` takes every field (an integer `limit`, not `60.0`); the first
  bad one answers `invalid`, its message starting with the field's path
  (`limit:`, `overlay.preset:`, `exceptions[2].exe:`).
- `gamesSettings` answers the defaults when the file is missing, and also
  when it does not hold valid settings (logged): limit 0, method early,
  shown, detailed, top-left, no exceptions.

### MangoHud's files

`gamesSet` writes games.json, then in `<config home>/MangoHud/`
`MangoHud.conf` (the global limit) and one file per exception
(`wine-<exe>.conf` when `wine`, else `<exe>.conf`, with its own limit),
each atomically: a fresh `.<name>.isla-tmp` (O_EXCL, O_NOFOLLOW) synced,
then renamed over the file (MangoHud's watch follows the rename). Each
file:

```
# Written by Isla (Settings > Games); replaced on every change.
horizontal=0
hud_compact=0
fps=1
frametime=1
frame_timing=1
cpu_stats=1
...                  (all 18 overlay keys, below, each 0 or 1)
throttling_status=1
position=top-left
fps_limit=60,0       (fps_limit=0 for no limit)
fps_limit_method=early
toggle_hud=Shift_R+F12
toggle_fps_limit=Shift_L+F1
no_display           (only when not shown)
```

- The overlay keys, in this order: `horizontal`, `hud_compact`, `fps`,
  `frametime`, `frame_timing`, `cpu_stats`, `cpu_temp`, `cpu_power`,
  `cpu_mhz`, `core_load`, `gpu_stats`, `gpu_temp`, `gpu_core_clock`,
  `gpu_mem_clock`, `gpu_power`, `vram`, `ram`, `throttling_status`. Every
  preset writes all of them, so the ones MangoHud shows unasked (`fps`,
  `frametime`, `frame_timing`, `cpu_stats`, `gpu_stats`; overlay_params.cpp)
  are always explicit. On: `fps` fps and frametime; `compact` horizontal,
  hud_compact, fps, frametime, cpu_stats, cpu_temp, gpu_stats, gpu_temp,
  ram, vram; `detailed` (the bottleneck view) fps, frametime, frame_timing
  (the graph), cpu_stats, cpu_temp, cpu_power, cpu_mhz, core_load,
  gpu_stats, gpu_temp, gpu_core_clock, gpu_mem_clock, gpu_power, vram,
  ram, throttling_status.
- `fps_limit=L,0`: Left Shift+F1 toggles the cap off and on in game.
- A file whose first line is exactly the header is Isla's: one no longer
  wanted is deleted (`removed`). Nothing else in the folder is touched.
- A target that is a regular file without the header (hand-written) is
  renamed to `<name>.bak` first (`backedUp`), unless a `.bak` exists:
  then the old `.bak` is kept and the file replaced. A symlink (Home
  Manager's old store link) is replaced by the rename, never followed.
- `failed` (with the error) when a write fails; files already written
  stay.

### Library

```
G = {"appid": "949230", "name": "Cities: Skylines II",
     "dir": "/srv/games-ssd/SteamLibrary/steamapps/common/Cities Skylines II",
     "exes": [{"exe": "Cities2", "wine": true}]}
```

- The libraries are the Workshop's (`libraryfolders.vdf`, see Library
  above); each `ok` one's `steamapps/appmanifest_*.acf` gives `appid`
  (digits), `name` (else the folder) and `installdir` (one plain name) ->
  `<library>/steamapps/common/<installdir>`. One entry per appid, the
  first library's. Steam's tools are left out: names starting `Proton`,
  `Steam Linux Runtime`, `Steamworks Common Redistributables`,
  `Steamworks Shared`, and appid 228980.
- `exes`: at most 8 files under `dir` to depth 2 (a file in `dir` is
  depth 0), symlinks never followed, at most 4000 entries looked at:
  `*.exe` in any case (`wine: true`, `exe` without `.exe`) and native ELF
  executables (an exec bit and ELF's magic, not `*.so`/`*.so.*`;
  `wine: false`, `exe` the file name). Left out: crash handlers (names
  containing `crashhandler` or `crashreport`), `UnityCrashHandler*`,
  `crashpad*`, `unins*`, `*redist*`, `dxsetup*`, `vc_redist*`, the folders
  `_CommonRedist` and `Redist`, and names an exception could not use.
  Order: a depth 0 exe beside a `<stem>_Data` folder (Unity) first, then
  depth 0, then by size (largest first), then by name; one per (`exe`,
  `wine`).
- Sorted by name (case folded, then as is), at most 2000 (`truncated`).

### Running games

```
R = {"appid": "949230", "name": "Cities: Skylines II", "exe": "Cities2",
     "wine": true, "pid": 246526, "mangohud": true}
```

- While on, `/proc` every 2 s; off, no thread. Steam starts each game
  under a `reaper` (comm) whose arguments hold `SteamLaunch` and
  `AppId=<digits>`. Among its descendants (the ppid map of
  `/proc/*/stat`) the game is the Wine process (exe ending in
  `wine-preloader`/`wine64-preloader`, or comm ending in `.exe`) with the
  largest RSS whose name is not a helper (Wine's and Steam's own:
  steam.exe, explorer.exe, services.exe, winedevice.exe, plugplay.exe,
  svchost.exe, rpcss.exe, tabtip.exe, xalia.exe, conhost.exe,
  wineboot.exe, start.exe, crashpad*, UnityCrashHandler*,
  CrashReportClient.exe, and MangoHud's blacklist, launchers included);
  without one, the native descendant with the largest RSS whose
  `/proc/<pid>/exe` lies in the game's folder.
- `exe`: a Wine process's name as MangoHud derives it: comm when it ends
  in `.exe` (any case), else the first cmdline argument with a `/` or `\`
  before its last character (its basename) or ending in `.exe`; without
  the extension. A long name (comm keeps 15 bytes) comes from the
  cmdline whole. Native: the exe's file name.
- `name`: the appmanifest's (the manifests are read again only when an
  unknown appid starts), else `exe`. `mangohud`: the process maps a
  `libMangoHud*` library; false means "restart the game to apply".
- Sorted by pid. The event comes once after the reply, then only when
  the list changed. `gamesWatch` again restarts the watch (and its first
  event); `on: false` stops it at once, never waiting for the thread,
  which sends nothing after.

## Monitors

Each screen's own settings over DDC/CI, on `/dev/i2c-N` at address `0x37`
(the user needs access to the device, usually the `i2c` group).

```
{"id": 1, "cmd": "monitorRead", "bus": 21}
    reply {"controls": [C]}
{"id": 2, "cmd": "monitorRead", "bus": 21, "control": "brightness"}
    reply {"controls": [C]}   that one alone, [] when it is not answered
{"id": 3, "cmd": "monitorSet", "bus": 21, "control": "overdrive", "value": "weak"}
    reply {"controls": [C]}   the one written, as it read back; merge by id
    error invalid | notFound | failed
```

A control `C` is one of

```
{"id": "brightness", "kind": "range", "value": 50, "min": 0, "max": 100, "step": 1}
{"id": "crosshair", "kind": "toggle", "value": false}
{"id": "overdrive", "kind": "choice", "value": "off", "choices": ["off", "weak", "medium", "strong"]}
```

| `id` | Kind | Choices | Code | Screens |
|---|---|---|---|---|
| `brightness`, `contrast` | range | | `10`, `12` | any |
| `colorPreset` | choice | `srgb`, `k6500`, `k7500`, `k9300`, `user` | `14` | any |
| `redGain`, `greenGain`, `blueGain` | range | | `16`, `18`, `1A` | any |
| `gameMode` | choice | `off`, `fps`, `rts`, `racing`, `gamer1`, `gamer2`, `gamer3` | `DC` | AOC |
| `gamma` | range | | `F8E112` | AOC |
| `overdrive` | choice | `off`, `weak`, `medium`, `strong` | `F8E151` | AOC |
| `gameColor`, `shadowControl` | range | | `F8E157`, `F8E158` | AOC |
| `lowBlue` | choice | `off`, `level1`, `level2`, `level3` | `F8E159` | AOC |
| `crosshair` | toggle | | `F8E15A` | AOC |
| `frameCounter` | choice | `off`, `topRight`, `bottomRight`, `bottomLeft`, `topLeft` | `F8E15B` | AOC |

- A full read takes a moment (up to 14 controls), so a `monitorSet` answers
  with only the control written. It reads and answers every control again
  when the write can have moved others: `gameMode`, `colorPreset` or a gain,
  or any write while a game mode was on before it (a game mode set on the
  monitor's own menu since the last read is not noticed).
- Only these codes are ever written: never the input, power or a reset.
- A control the monitor does not answer is left out, so a screen without
  DDC/CI gives `[]`. A choice whose current value has no word here has
  `"value": null`.
- `max` and the number of choices come from the monitor's own maximum.
- AOC is read from the EDID's manufacturer id.
- `bus` must be a connected screen's (`notFound` otherwise, and no device is
  opened): the connector's `ddc` or `i2c-N` link in `/sys/class/drm`, or,
  for a driver without them (NVIDIA), a bus of the same GPU whose EDID is
  the connector's.
- A reply is believed only with its checksum, code and result right (a
  monitor replays the previous reply for a code it lacks); a read is tried
  5 times. A write is done only when it reads back, also 5 times, else
  `failed`.
- Each bus has its own thread: one operation at a time, in the order they
  came.
- Inside a sandbox every bus is an in-memory fake AOC monitor with all the
  controls; no i2c device is opened. Its knobs and call log are the fake
  ddcutil's ([docs/sandbox.md](../../docs/sandbox.md)).

## NixOS switch

A listener for the user's `switch` command, for the whole process (no bus,
so inside a sandbox too: the sandbox sets its own `XDG_RUNTIME_DIR`).

- Socket: `ISLA_SWITCH_SOCKET`, else `$XDG_RUNTIME_DIR/isla/switch.sock`;
  neither set means no listener (a stderr line). A missing parent directory
  is created 0700; a file already at the path is removed, then the socket
  is bound and made 0600. stdin closing removes it.
- Accepting blocks: at rest the listener costs nothing. Each connection
  gets a reader thread, at most 8 at once (more are closed at once). A line
  longer than 64 KiB is skipped whole; a leading `@nix ` is dropped; a line
  that is not JSON or not one of the writers' is ignored. A marker is the
  whole of its connection: the reader closes it after the line. A
  connection joins once a line parses (a nix action or a marker). Until
  then it keeps a 15 min read timeout (long enough for a whole system's
  evaluation before nix's first line), and when all 8 slots are taken a
  new connection evicts the oldest one that has not joined (shut down, its
  reader ends), so silent or junk writers cannot lock nix out; only when
  every slot has joined is a new one refused.
- Readers never touch stdout: they parse and update one shared run (a
  mutex and a condition variable), so nix's blocking log writes are always
  drained. One emitter thread sends the latest state, at most one event
  every 250 ms, and only when it differs from the last sent.

### Writers

- nix, through `--option json-log-path <socket>`: each nix process
  connects and writes its internal-json log: `{"action": "start", "id": N,
  "type": T, ...}`, `{"action": "stop", "id": N}`, `{"action": "result",
  "id": N, "type": R, "fields": [...]}`, `{"action": "msg", "level": L,
  "msg": "..."}`.
- the `switch` script, one connection per line:
  `{"isla": "switch", "phase": "start"}` and
  `{"isla": "switch", "phase": "end", "status": 0}`.

### The run

- A `start` marker starts a "marked" run; a nix line on a connection while
  no run is `running` starts an unmarked one. Either: state `running`,
  phase `evaluating`, counts 0, error "". A nix connection joins the run
  with its first line.
- Each connection maps the ids of its builds and copy paths activities to
  their types (from `start`), at most 256 open at once; others are not kept. A
  progress result (type 105) on a builds activity (type 104) sets the
  builds' done and expected to `fields[0]` and `fields[1]`; on a copy paths
  activity (type 103, substitutions) the downloads'.
- The phase, recomputed on every change: `building` while the builds'
  activity is open (not stopped, its connection open), expected > 0 and
  done < expected; else `downloading`, the same for the downloads; else
  `activating` once every nix connection of the run has closed (at least
  one joined); else unchanged. Only an open activity holds its phase: nix
  often stops its builds activity below the expected count (the fixture
  ends at 7 of 8), and the last counts stay in the event.
- `done` and `expected` in the event: the downloads' while `downloading`,
  else the builds'.
- The first `msg` of level 0 (an error) of a run sets the error; later ones
  are dropped (a failing leaf comes first, then every parent says only "1
  dependency failed"), and so is "error (ignored): ..." (nix's own note for
  a failed json-log-path connect, which fails nothing). The text is
  `raw_msg` when present (nix 2.34 puts up to three stack frames with code
  excerpts before the real line in `msg`; `raw_msg` is the error alone),
  else `msg`; then ANSI escapes removed, a leading `error:` removed, each
  line trimmed, empty lines dropped, a build failure's `Output paths:`
  list and `For full logs, run:` hint dropped, store paths shown by name
  (`/nix/store/<hash>-` removed), joined with "\n". The head (before
  `Last N log lines:`) is cut at 600 characters; of the log tail (25 lines
  by default) only its last line stays, whole up to 600, after the
  `Last N log lines:` line.
- The `end` marker: `done` for status 0 and for 4 (nixos-rebuild: the new
  generation is active but some units failed), else `failed`. The status
  goes in the event; the error stays what nix said, "" when it said
  nothing, so the island picks its own words.
- An unmarked run ends when its last nix connection closes: `failed`
  (status 1) if an error came, else `done` (status 0).
- A marked run with no nix connection open and no marker for 30 min goes
  `idle` (the script was killed before its end). The emitter's wait has
  this timeout only while a run is `running`; otherwise it waits with none.

### The event

```
{"event": "switch", "state": "running", "phase": "building", "done": 41, "expected": 63, "error": "", "status": 0}
```

`state`: `idle`, `running`, `done`, `failed`. Nothing is sent at start: the
island assumes `idle`. Fixtures (trimmed from a real `nix build` with
`json-log-path`, each line `<ms> <json>`): `sandbox/fakes/switch/switch-ok.jsonl`
and `switch-fail.jsonl`, plus `switch-chain.jsonl` (a leaf failing under two
parents) and `switch-eval.jsonl` (an evaluation error thrown deep in a call
chain); `src/switch/tests.rs` replays excerpts of the first two and
`src/switch/real_logs.rs` the last two.

## Sound cards

The Settings app's Sound reads its sound cards here (`src/audio/`), so the
whole PipeWire graph is parsed once in the helper, never on the island's
GUI thread. No bus, so inside a sandbox too (the sandbox's own PipeWire).

`{"cmd": "audioCards"}` runs `pw-dump` (from PATH, as an argv, never a
shell; `ISLA_PW_DUMP` replaces it, the sandbox's
`tools/audio/fake-pw-cards.sh`) on its own thread and replies:

```
{"cards": [{"id": 77, "description": "Built-in Audio",
            "profiles": [{"index": 1, "description": "Analog Stereo Output"}],
            "current": 1}],
 "rate": 48000}
```

- `cards`: every `PipeWire:Interface:Device` whose `media.class` is
  `Audio/Device`. `current` is the index of its `Profile` param, -1
  without one. `profiles` are its `EnumProfile` entries whose `available`
  is not `"no"`, plus the one in use; each `description` is the profile's
  description, else its name, else `Profile <index>`. A card's
  `description` is its `device.description`, else `device.nick`, else
  `device.name`, else `Sound card`. A card left with no profile is left
  out.
- `rate`: the `rate` of the first `Format` of the first `Audio/Sink` node
  in state `running` that has a positive one; 0 while nothing plays.
- It always succeeds: a pw-dump that cannot run, fails, prints no JSON
  array or runs past 5 s (it is killed then) is `{"cards": [], "rate":
  0}`, with a stderr line (pw-dump's own stderr goes to the helper's).
  Invalid UTF-8 in the dump becomes U+FFFD rather than losing it.

The fields keep the island's earlier JavaScript (`cards.js`) semantics;
`src/audio/tests/` checks them against its recorded outputs on a real
host's dump (scrubbed) and on edge cases.

## Peripherals

Logitech mice (HID++ 2.0) and Centurion headsets, read and written, and
Keychron keyboards, only read, on
`/dev/hidraw*` (`src/peripherals/`). The nodes are those of vendor 046d
whose report descriptor declares HID++ (page 0xff00, report 0x11) or
Centurion (page 0xffa0, report 0x50 or 0x51); the kernel's per device
children of a receiver are left out. The seated user needs access to them
(`modules.isla.peripherals.enable`). A control is listed only when the
device answers it.

A Keychron keyboard (vendor 3434) is one device whichever way it is
connected: its own raw HID node (page 0xff60) on its cable, a Keychron Link
receiver (d030, d031) whose command 0xb2 tells which keyboard is connected,
or a Bluetooth node, which is never opened. Its battery is command 0xa4,
which Keychron's stock firmware does not have: without an answer `battery`
is null. On Bluetooth BlueZ tells it, for the device at `address`.

**Sandbox fence:** inside an isla-sandbox no hidraw node is opened: an
in-memory mouse, headset and keyboard answer instead. The state
file must lie under the sandbox's directory.

### Requests

```
{"id": 1, "cmd": "peripheralsWatch", "on": true}     reply {"watching": true}
    then at once and on every change: {"event": "peripherals", "devices": [D]}
{"id": 2, "cmd": "peripheralSet", "device": "mouse-0a1b2c3d", "control": "dpi", "value": 800}
    reply {"controls": [C]}   all of the device's, read back
    error notFound | invalid | offline | failed
```

The device goes in `device`: `id` is the request's own.

```
D = {"id": "mouse-0a1b2c3d", "kind": "mouse", "name": "PRO X2 SUPERSTRIKE",
     "online": true, "connection": null, "address": null,
     "battery": {"percent": 35, "charging": false}, "controls": [C]}
C = {"id": "reportRate", "kind": "choice", "value": "hz1000", "choices": [..],
     "blockedBy": "onboardProfile"}
```

`id` is opaque and stable (the mouse's unit id, the headset's serial, the
keyboard's product id). `connection` is a keyboard's: `cable`, `bluetooth`
(with its `address`) or `receiver`.
`battery` is null without one. An offline device keeps its last values.
`C` is a `toggle`, a `range` (`min`, `max`, `step`), a `choice` or `bands`
(`values`, `min`, `max`, `labels`).

|Control|Kind|Feature|Notes|
|---|---|---|---|
|`onboardProfile`|toggle|0x8100|true: the profile in the mouse's memory rules|
|`dpi`|range|0x2202, 0x2201|a value between two of the sensor's goes to the nearest|
|`reportRate`|choice|0x8061, 0x8060|`hz125` to `hz8000`, those the device lists; the rate of the connection in use, cable or receiver|
|`actuationLeft`, `actuationRight`|range|0x1b0c|analog buttons only, the device's maxima|
|`rapidTriggerLeft`, `rapidTriggerRight`|range|0x1b0c|from 1|
|`hapticsLeft`, `hapticsRight`|range|0x1b0c|0 is off|
|`sidetone`|range|0x0604|in the headset's own steps|
|`micMute`|toggle|0x0601|never remembered|
|`micNoiseReduction`|toggle|0x0602||
|`ecoMode`|toggle|0x0618||
|`autoSleep`|range|0x0108|minutes, 0 to 255|
|`equalizer`|bands|0x020d|whole dB per band of the active slot; labels are the centre frequencies|

`dpi` and `reportRate` carry `"blockedBy": "onboardProfile"` while it is
on; setting them then is `invalid`.

### Remembered values

What `peripheralSet` wrote is kept in `$XDG_STATE_HOME/isla/peripherals.json`
(else `~/.local/state`) and written again when the device comes back: found
at start, plugged in, or reconnecting after sleep or power off. Nothing the
user did not set through Isla is ever written. The helper starts watching the
devices at start when something is remembered, else at the first request.

### On the wire

Every request carries software id 7 (the kernel uses 1, Solaar 11), and a
reply counts only with the same device index, feature index, function and
id. The thread sleeps in `poll`; batteries are read every 5 minutes and on
the devices' own notices. A Keychron Link gives no notice, so it is asked
every 30 seconds, and when a node comes or goes, who is connected.
