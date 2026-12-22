# The helper protocol

A helper is any program. The shell starts the manifest's `helper` command in
the plugin's folder (a first word with a `/` is relative to it) through
`isla-plugin helper`, and they exchange one JSON object per line on stdin and
stdout. It is the protocol of Isla's own helpers (`CoreProcess`).

## One exchange per message type

`>` is shell to helper, `<` helper to shell.

Ready, the first line, within 3 seconds of starting:

```
< {"event": "ready"}
```

Settings, a request sent after `ready` and on every change:

```
> {"id": 1, "cmd": "settings", "values": {"greeting": "Hi", "loud": false}}
< {"id": 1, "ok": true, "result": null}
```

A request made by `plugin.helper.request("greet", {who: "Ada"}, callback)`, and
its reply:

```
> {"id": 2, "cmd": "greet", "who": "Ada"}
< {"id": 2, "ok": true, "result": "Hi, Ada"}
```

A refusal; the callback gets `(false, "unknown", "no such command")`:

```
> {"id": 3, "cmd": "nope"}
< {"id": 3, "ok": false, "error": "unknown", "message": "no such command"}
```

An event, at any time; it arrives in the helper's `message` signal. Names other
than `ready` and `failed` are yours:

```
< {"event": "greeting", "text": "Hi, Ada"}
```

Giving up: the shell stops the helper for good and shows the reason:

```
< {"event": "failed", "reason": "no token configured"}
```

## Limits and lifetime

- A line is at most 65536 bytes; 200 lines a second, with bursts of 2000. Over
  either, the helper and its process group are killed and the plugin fails.
- stderr goes to the shell's log, 5 lines a second (burst 50); the rest is
  dropped.
- An exit restarts it after 1, 2, 4, 8 and 16 seconds, then the shell gives
  up. A minute of running clears the count.
- When the plugin is disabled or the shell ends, the process group is killed
  at once (SIGKILL), with no time to shut down: save state as you go. A helper
  that sees stdin close should exit.
- Flush after each line.
