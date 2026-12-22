// The protocol side of CoreProcess: one JSON line from the helper routed to its event, part handler or reply callback, and the callbacks lost when the process stops.
.pragma library

// `core` is the CoreProcess: its `pending` and `parts` maps and `event`.
function handle(core, line) {
    let message;
    try {
        message = JSON.parse(line);
    } catch (e) {
        console.warn(core.name + ": bad line", line);
        return;
    }
    if (message.event !== undefined) {
        core.event(message);
        return;
    }
    if (message.part !== undefined) {
        const take = core.parts[message.id];
        if (take)
            take(message.part);
        return;
    }
    delete core.parts[message.id];
    const callback = core.pending[message.id];
    if (callback) {
        delete core.pending[message.id];
        callback(message.ok, message.ok ? message.result : message.error, message.message ?? "");
    } else if (!message.ok) {
        console.warn(core.name + ":", message.error, message.message ?? "");
    }
}

// Every request in flight is lost with the process.
function lose(core) {
    const lost = core.pending;
    core.pending = {};
    core.parts = {};
    for (const id in lost)
        lost[id](false, core.name + " stopped", "");
}

// Handles the queued lines for about a millisecond, at least one; `all`
// empties the queue.
function drain(core, all) {
    const start = Date.now();
    while (core.lines.length > 0) {
        try {
            core.handleLine(core.lines.shift());
        } catch (e) {
            console.warn(core.name + ": a reply's handler failed:", e);
        }
        if (!all && Date.now() - start >= 1)
            break;
    }
}

// After a stop: whether to start again. Five times in a row, then `failed`.
function countRestart(core) {
    if (!core.wanted || core.failed)
        return false;
    core.restarts++;
    core.failed = core.restarts > 5;
    return !core.failed;
}
