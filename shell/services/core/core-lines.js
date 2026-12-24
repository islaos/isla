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

// CoreProcess's `request`: nothing for a helper that is off, else written
// now or queued until it is ready.
function request(core, cmd, args, callback, onPart) {
    if (!core.allowed)
        return 0;
    core.wanted = true;
    const id = core.nextId++;
    const message = Object.assign({}, args || {}, {
        "id": id,
        "cmd": cmd
    });
    if (callback)
        core.pending[id] = callback;
    if (onPart)
        core.parts[id] = onPart;
    if (core.available)
        core.write(message);
    else
        core.queue.push(message);
    return id;
}

// `allowed` went false. A running process loses its requests when it stops.
function disallow(core, running) {
    core.available = false;
    core.queue = [];
    if (!running)
        lose(core);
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
    if (!core.wanted || !core.allowed || core.failed)
        return false;
    core.restarts++;
    core.failed = core.restarts > 5;
    return !core.failed;
}
