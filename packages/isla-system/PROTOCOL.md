# isla-system protocol

JSON lines over stdio, like isla-paseo. The island
(`shell/services/core/IslaSystem.qml`) starts one long-running helper and
writes one request per line to its stdin; the helper writes replies and
events, one per line, to stdout. Logs go to stderr and never carry a code
or a PIN.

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
its own words in `message`), and the pairing results below.

The helper is organised by area (`src/bluez/`, `src/login.rs`,
`src/sleep.rs`, `src/power.rs`, `src/gamemode.rs`, `src/sampler/`).
Each area handles its own commands. Every call to a service runs on
its own thread, so stdin is never blocked; the sampler (System sampler
below) runs whether or not there is a system bus, inside a sandbox too.

## Bluetooth

The helper serves an `org.bluez.Agent1` at `/org/isla/bluez/agent` on the
system bus with the `KeyboardDisplay` capability. Every question bluetoothd
asks becomes a `request` event; the island answers it with `answer`.

### Registration

- The agent registers with `org.bluez.AgentManager1` at start and again
  every time `org.bluez` gets a new owner (bluetoothd restarted). It waits
  on `NameOwnerChanged`; nothing polls.
- **Not the default agent** unless asked: one bluetoothd allows a single
  default agent, and on the desktop Noctalia holds it until it is removed.
  As a plain agent it still gets every question about the pairings it
  starts itself (`pair` below): BlueZ asks the caller's own agent first,
  then the default one. Incoming pairings and `AuthorizeService` go to the
  default agent.
- `ISLA_BT_DEFAULT_AGENT=1` in the helper's environment, or the request
  `agent {"default": true}`, makes it the default (`RequestDefaultAgent`).
  `agent {"default": false}` gives the default up by registering again as
  a plain agent. The removal slice flips the island to ask for it.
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
  `processes`. An unknown kind, an empty or non-array `kinds`: `invalid`,
  the watch unchanged.
- The reply is sent by the sampler thread once the watch is applied (NVML
  loaded if `gpu` is among the kinds for the first time). `gpu` is false
  when NVML is missing, fails to init, has no device, or
  `ISLA_SYSTEM_GPU=0`, and also while no watch has asked for `gpu` yet;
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
 "gpu": {"usage": 56, "temp": 61, "memUsed": 3328000000, "memTotal": 8589934592, "power": 118.4},
 "sensors": {"nvme": 41.0},
 "load": {"one": 1.2, "five": 0.9, "fifteen": 0.7, "uptime": 274380},
 "processes": [{"name": "chrome", "cpu": 9.4, "memory": 3435973836}]}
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
  function is closed uninitialised, and a failure after init calls
  `nvmlShutdown` and closes it; the answer is kept for the helper's life.
  Each sample: utilization (`usage`), temperature, memory info and power
  usage (mW / 1000); a failing call makes its fields null. `gpu` is null
  when NVML is unavailable or hidden.
- `sensors.nvme`: the highest `temp1_input` among hwmons named `nvme`;
  null when none.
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

The fixed files (`/proc/stat`, `/proc/meminfo`, `/proc/net/dev`,
`/proc/loadavg`, `/proc/uptime`, the hwmon and cpufreq inputs) are opened
once and re-read in place; only `/proc/<pid>/stat` is opened each refresh.

### Fake mode

`ISLA_SYSTEM_FAKE=1`: every kind comes from a synthetic machine whose
numbers move a little each sample (a deterministic wave), and the host is
never read: CPU about 13% of 20 cores at 4200 MHz and 54 degrees; GPU
"NVIDIA GeForce RTX 3060 Ti" at 56%, 61 degrees, 3.1 of 8 GiB, 118 W;
memory 19.6 of 31 GiB, swap 0 of 8 GiB; disks `/` 412 of 931 GiB and `/home`
1.3 of 1.8 TiB (the card reads GB and TB); network `enp6s0` about 7.9 Mb/s down and 0.4 Mb/s up, 14
hidden; NVMe 41 degrees; load 1.2, 0.9, 0.7, up 3 days 4 h; processes
chrome, slack, zed and spotify. The timing is the real one.
`ISLA_SYSTEM_GPU=0` hides the GPU in either mode (reply `gpu` false, `gpu`
null in samples).
