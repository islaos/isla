# Polkit agent

The polkit authentication agent, whose password dialog the island draws.

The password goes from the island to polkit's own helper, and the helper, never this agent, tells polkitd who authenticated. One request is on screen at a time and the rest wait in order. The agent is off unless `ISLA_POLKIT=1`, since a session takes only one and the host may have its own.

- Registration, requests and the password: [`PROTOCOL.md`](../../PROTOCOL.md), "Polkit"
- The dialog: [`shell/polkit`](../../../../shell/polkit)

<!-- pages:start -->

## Small folders

- `agent/`: `org.freedesktop.PolicyKit1.AuthenticationAgent`: polkitd's `BeginAuthentication` waits its turn (one request on the island at a time, the rest in arrival order), runs on a thread of its own (flow/), and answers once the request ends; `CancelAuthentication` ends it, queued or shown.
- `flow/`: One request on the island, on a thread of its own: the `polkitRequest` event, then helper sessions one after another until polkit's helper says SUCCESS, the island or polkitd cancels, or the helper fails before any response.
- `helper/`: One conversation with polkit's helper, as libpolkit-agent-1 holds it (polkitagentsession.c): the socket-activated helper at `/run/polkit/agent-helper.socket` (the user's name, then the cookie), else the setuid `/run/wrappers/bin/polkit-agent-helper-1 USER` (the cookie on stdin).
- `register/`: The agent's registration with polkitd (`Authority.RegisterAuthenticationAgent`) for the user's display session: at start, every time polkitd (re)appears on the bus, and, while not registered, whenever retry.rs sees a reason (polkit's agents or the user's display session changed).
- `subject/`: Who asks and who may answer: the requesting process as the kernel reports it (process.rs), whether a desktop entry runs a given program (resolve.rs), and here the users polkitd lets authenticate, the first one to ask for, and their names.
- `tests/`: The conversation with a helper: what each line and island input does, and the bytes the helper receives (its user, the cookie, then each response on a line of its own).

## Files

- `mod.rs`: The polkit authentication agent: polkitd's `BeginAuthentication` becomes a dialog on the island, the password goes from the island to polkit's own helper, and the helper (never this agent) tells polkitd who authenticated.
- `queue.rs`: The requests polkitd has open: each one's inputs (the helper's lines, the island's answers, cancellations) by request id and cookie, and the turn that lets one request at a time reach the island while the rest wait in arrival order.
- `retry.rs`: Reasons to try registering again while not registered, each on a thread of its own: polkitd's `Authority.Changed` (an agent registered, unregistered or vanished, as another agent does at a switch), and the user's logind `Display` changing (a display session that appears after the island started).
- `words.rs`: What polkit's message says the program wants to do: the message with its "Authentication is required to" taken off (the agent registers with the C locale, so polkitd's messages are English), for the island's title "{program} wants to {what}"; a message in any other shape gives nothing, and the island shows the message itself.

<!-- pages:end -->
