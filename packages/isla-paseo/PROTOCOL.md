# isla-paseo protocol

JSON lines over stdio, like isla-calendar. The island
(`shell/services/paseo`) writes one request per line to the helper's stdin;
the helper writes replies and events, one per line, to stdout. Logs go to
stderr. Times are Unix milliseconds.

```
request  {"id": 7, "cmd": "respond", "agentId": "a2", "requestId": "perm-a2", "actionId": "once"}
reply    {"id": 7, "ok": true, "result": {}}
error    {"id": 7, "ok": false, "error": "notFound", "message": "..."}
event    {"event": "prompt", "prompt": {...}, "fresh": true}
```

Replies can arrive in any order. At start the helper emits
`{"event": "ready", "version": "0.1.0", "fake": false}`.

Error codes (`error`): `offline` (not connected to the daemon), `notFound`
(the request is no longer pending), `invalid` (bad fields, unknown
command), `readOnly` (`ISLA_PASEO_READONLY=1`).

## The daemon

The helper is the only part of Isla that talks to the Paseo daemon. It
reads `$PASEO_HOME/paseo.pid` (default `~/.paseo`) for the address the
daemon listens on (`listen`: `host:port` or a Unix socket path) and its
`serverId`, and signs in with the per-run `local-credential` from the same
directory (the daemon admits it only for the address in its pid file; with
no daemon password it needs none). `ISLA_PASEO_LISTEN` overrides the
address. It speaks the daemon's WebSocket protocol at `/ws` directly:

- `hello` (`clientType` `cli`, protocol 1, capabilities
  `explicit_event_subscriptions`, `selective_agent_timeline`,
  `hello_rejection`, `all_providers`), then waits for `server_info`.
- `session.events.set_subscription.request` for
  `agent_attention_required`, `agent_permission_request` and
  `agent_permission_resolved`, with `notifications: false`: the daemon
  never picks Isla to show its notifications.
- `fetch_agents_request` (`scope: active`, subscribed) for the snapshot and
  `agent_update` after it.
- `agent.timeline.set_subscription.request` for the running agents (at
  most 20): their latest tool call is the agent's `verb`.
- `{"type": "ping"}` every 15 s; no frame for 40 s ends the connection.

It reconnects after 1, 2, 4, 8 and then every 15 s. Answers go out as
`agent_permission_response`, built like Paseo's app builds them.

## Data

Agent:

```
{"id": "a2",
 "title": "Audit motion tokens",          // "New agent" when untitled
 "provider": "codex",                     // the daemon's provider id
 "providerLabel": "Codex",                // display name ("omp-frontend" shows as "omp")
 "model": "GPT-5.4",
 "state": "running",                      // waiting | failed | running | done | idle
 "project": "Paseo",                      // placement projectName, may be ""
 "workspace": "redesign-interface-animations",
 "parentId": "",                          // label paseo.parent-agent-id: its orchestrator
 "startedAt": 1791000000000,              // the running turn's start, else null
 "updatedAt": 1791000000000,
 "verb": "Reading theme.ts",              // what a running agent does now, may be ""
 "error": "",                             // lastError of a failed agent
 "prompts": [Prompt]}                     // its pending requests
```

`state` is Paseo's state bucket: `waiting` (needs input), `failed`,
`running` (initializing too), `done` (finished, not yet seen in Paseo) and
`idle` (seen).

Prompt (a pending permission request):

```
{"id": "perm-a2", "agentId": "a2",
 "kind": "command",          // command | edit | read | fetch | search | tool | question | plan | mode
 "name": "shell", "title": "Run tests",
 "detail": "npx vitest run", // the command, file, URL, query or title
 "reason": "Check that ...", // the request's description
 "plan": "",                 // a plan's text
 "questions": [{"text": "...", "header": "Escape", "options": [{"label": "...", "description": ""}],
                "multi": false, "other": true, "empty": false, "placeholder": ""}],
 "actions": [{"id": "once", "label": "Allow once", "behavior": "allow", "variant": "primary"}]}
```

`actions` are the provider's, else Deny and Allow (Implement for a plan),
as Paseo's app shows them; a question has none. `other`: the question
takes a typed answer (it allows one, or has no options).

## Requests

| cmd | args | result |
|---|---|---|
| `state` | | `{state, serverId, agents}` |
| `respond` | `agentId`, `requestId`, and one of `actionId`, `answers` (`{header: text}`), `dismiss: true` | `{}` once sent; the outcome comes as `resolved` |

`answers` are keyed by each question's `header`, multi-select labels
joined by `, `; the request's own input goes back with them. `dismiss`
sends empty answers when every question is an optional comment, else
denies with "Dismissed by user".

## Events

| event | fields | when |
|---|---|---|
| `status` | `state` (`online`, `offline`, `denied`, `incompatible`), `serverId`, `message` | the connection changed |
| `agents` | `agents` | the full list after (re)connecting; `[]` when the connection is lost |
| `agent` | `agent` | one agent changed |
| `removed` | `id` | an agent left (archived, deleted) |
| `prompt` | `prompt`, `fresh` | a request appeared; `fresh` false for ones pending when the snapshot came (those are in `agents` already) |
| `resolved` | `agentId`, `requestId`, `outcome` (`allowed`, `always`, `denied`, `answered`, `gone`), `by` (`isla`, `paseo`) | a request ended; `gone` when it left without a resolution |
| `finished` | `agentId`, `durationMs` (or null) | an agent's turn finished |
| `failed` | `agentId`, `error` | an agent's turn failed |

## Fake mode

`ISLA_PASEO_FAKE=1` replaces the daemon with a scripted one: it sends the
same session messages into the same tracker, so events look exactly like
real mode's. `ISLA_PASEO_FIXTURE` names the fixture (default: the packaged
`fixtures/agents.json`, the redesign prototype's timeline);
`ISLA_PASEO_FAKE_PAUSED=1` starts with the clock held at 0 s.

Fixture: `serverId`; `agents` (`id`, `title`, `provider`, `model`,
`project`, `workspace`, `status` running or idle, `since` seconds running,
`parent`, `hidden` until spawned); `timeline` steps
`{"at": seconds, "agent": id, "do": step}` with `do` one of `run`, `tool`
(`detail`: a tool call detail), `ask` (`request`: a permission request),
`finish`, `fail` (`error`), `spawn`, `idle`. An allowed answer makes the
agent run a command and finish 4 s later; a denied one stops it.

Packaged timeline: a2 asks to run a command at 5.1 s, s1 finishes at
12 s, e1 asks a question at 15.3 s, w1 (o1's) finishes at 17.7 s, r1 (o1's)
starts at 22 s and finishes at 37 s, d1 finishes at 27 s, c1 fails at
36 s.

| cmd | args | does |
|---|---|---|
| `fakeAt` | `t` (seconds) | runs the timeline to `t`; earlier than now restarts first |
| `fakePause` | `on` | holds or releases the clock |
| `fakeOffline` | `on` | the daemon goes away (`status` offline, `agents` empty) or comes back |
| `fakeResolve` | `requestId`, `behavior` (allow, deny), `actionId`?, `answers`? | answers as if in the Paseo window (`by: paseo`) |
| `fakeReset` | | back to 0 s and a fresh snapshot |
