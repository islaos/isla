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

Error codes (`error`): `offline` (no system bus), `notFound` (no such
pairing request, or no such device), `invalid` (bad fields), `unknown` (an
unknown command), and the pairing results below.

The helper is organised by area (`src/bluez/` today). Each area handles its
own commands; the System glance's sampler (`watch {kinds, interval}`,
`unwatch`) joins as another module beside it, sampling only while watched.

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
