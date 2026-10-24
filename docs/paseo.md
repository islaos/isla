# Paseo agents in the pill

Isla shows the agents of Paseo (the app that runs local AI coding agents)
and answers their prompts. The Paseo fork stays untouched: Isla is one more
client of the Paseo daemon's WebSocket.

## Pieces

|Piece|What|
|---|---|
|`packages/isla-paseo`|the helper, the only part that talks to the daemon (its `PROTOCOL.md`): finds it through `~/.paseo/paseo.pid`, signs in with the local credential, follows agents, prompts and the running agents' timelines, sends answers; a fake mode replays the redesign prototype's timeline|
|`shell/services/paseo/Paseo.qml`|the store: runs the helper, keeps `agents` and `prompts`, `respond()`, `open(agentId)`, `openApp()`|
|`shell/glances/agents/live/Agents.qml`|what the views read (counts, sections, receipts) and where prompts and finished turns land on the islands|
|`shell/glances/agents/`|the glances: `agents` (row, mini, overview card), `agentask` (a prompt), `agentnote` (a finished or failed turn); `parts/` the star, tiles, the Home chip|

## What shows where

|Moment|Surface|
|---|---|
|agents run|the chip after Home's clock at rest: the star (Laguna) and the running count; the `agents` tile on the panel's hub (in the carousel too when put in the pill)|
|an agent waits|the chip turns Coral with a dot and the waiting count; the `agents` glance goes live (rank 15, under a call and a meeting) and becomes the rest target, its pager dot in the accent|
|a new prompt|on the focused island a temporary glance `agentask` that never leaves by time (like a ringing call); on a busy island an ear. At most three at once; the rest wait in the overview|
|a click on it|the prompt card: who asks what, the command in mono (or the file, the plan), the reason and the provider's actions; a question shows its options and the reply field|
|answered|the card shrinks to its receipt ("Allowed", "Denied", "Answered"; "... in Paseo" when the answer came from Paseo's window) for 900 ms and closes; the prompt leaves every island|
|a turn ends|a peek `agentnote`: "Done in 2m 14s" with the workspace (3 s), or the error (5 s). It waits while the island is busy or shows a prompt; several waiting become "N agents finished", which opens the overview. None while Paseo's window has the keyboard|
|a click on the `agents` glance|the overview: Waiting (Review opens the prompt), Running (verb and the turn's clock), Done (finished, not yet seen in Paseo); Open Paseo|

Subagents (the agents an orchestrator starts, label
`paseo.parent-agent-id`) stay out of the overview, the counts and the
peeks: their orchestrator stands for them. One that waits for an answer
still shows, in Waiting with "Started by" its orchestrator, and its
prompt arrives like any other, so it never stalls unseen.

Keys in a prompt card: 1 to 9 pick the matching action or option (their
hints are on screen); Enter sends only from the reply field, so no key
allows anything by default; Esc closes the card and the prompt keeps
waiting in the overview.

Every "open" goes to Paseo's window: `paseo-desktop
paseo://h/<serverId>/agent/<agentId>`, which the running app routes to that
agent (`ISLA_PASEO_DESKTOP` names another binary).

While the helper is connected, Paseo's own desktop notifications (desktop
entry `paseo-desktop`, app `Paseo`) go to the notification history only:
the island already shows those moments. When the daemon is down the
glance and the chip disappear and the notifications show again.

## Trying it in the sandbox

Never answer a prompt of the live daemon from a test: those are real
agents. The sandbox runs the fake helper on its own (`ISLA_PASEO_FAKE=1`
unless it starts with `--with-real-paseo`, `docs/sandbox.md`); the lines
below pick a fresh build and a paused clock:

```bash
(cd packages/isla-paseo && cargo build --release)
export ISLA_DEV=1 ISLA_PASEO_FAKE=1 ISLA_PASEO_FAKE_PAUSED=1 \
  ISLA_PASEO_BIN=$PWD/packages/isla-paseo/target/release/isla-paseo \
  ISLA_PASEO_FIXTURE=$PWD/packages/isla-paseo/fixtures/agents.json \
  ISLA_PASEO_DESKTOP=/path/to/a/logging/script
eval "$(nix run .#isla-sandbox -- start ./shell)"
S="nix run .#isla-sandbox --"
$S qs ipc call isladevpaseo at 6        # the permission prompt arrives
$S qs ipc call isladevpaseo at 16       # done peeks, the question
$S qs ipc call isladevpaseo overview DP-2
$S qs ipc call isladevpaseo resolve perm-a2 deny   # "Denied in Paseo"
$S qs ipc call isladevpaseo offline 1   # the daemon goes away
$S qs ipc call isladevpaseo state
```

`shell/dev/paseo/PaseoDev.qml` lists every hook. To check real mode
against the live daemon without touching its agents, run the helper alone
with `ISLA_PASEO_READONLY=1`: it connects and reports, and refuses every
`respond`.
