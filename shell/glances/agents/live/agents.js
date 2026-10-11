// Pure helpers of the agents glance: counts, the overview's sections with orchestrators over their agents, and its copy.
.pragma library

// Agents the island shows: anything but idle (seen, finished) ones.
function shown(agents) {
    return agents.filter(a => a.state !== "idle");
}

function counts(agents) {
    const n = state => agents.filter(a => a.state === state).length;
    return {
        running: n("running"),
        waiting: n("waiting"),
        done: n("done") + n("failed")
    };
}

// "3 running, 1 waiting", "2 done", "Nothing running".
function summary(c) {
    const parts = [];
    if (c.running > 0)
        parts.push(c.running + " running");
    if (c.waiting > 0)
        parts.push(c.waiting + " waiting");
    if (parts.length === 0 && c.done > 0)
        parts.push(c.done + " done");
    return parts.length > 0 ? parts.join(", ") : "Nothing running";
}

function section(state) {
    return state === "waiting" ? "Waiting" : state === "running" ? "Running" : "Done";
}

// The overview: Waiting (every waiting agent, flat), Running and Done
// (top-level agents, each orchestrator followed by its own agents one
// level in, whatever their state). An agent whose orchestrator is not
// shown stands on its own. Rows: { agent, depth, parent (title) }.
function sections(agents) {
    const list = shown(agents);
    const byId = {};
    for (const a of list)
        byId[a.id] = a;
    const childrenOf = id => list.filter(a => a.parentId === id);
    const top = a => !a.parentId || !byId[a.parentId];
    const out = [];
    const waiting = list.filter(a => a.state === "waiting").map(a => ({
                agent: a,
                depth: 0,
                parent: byId[a.parentId] ? byId[a.parentId].title : ""
            }));
    if (waiting.length > 0)
        out.push({
            name: "Waiting",
            rows: waiting
        });
    for (const name of ["Running", "Done"]) {
        const rows = [];
        for (const a of list.filter(x => top(x) && x.state !== "waiting" && section(x.state) === name)) {
            rows.push({
                agent: a,
                depth: 0,
                parent: ""
            });
            for (const c of childrenOf(a.id))
                rows.push({
                    agent: c,
                    depth: 1,
                    parent: a.title
                });
        }
        if (rows.length > 0)
            out.push({
                name: name,
                rows: rows
            });
    }
    return out;
}

// "2m 14s", "45s", "1h 3m".
function duration(ms) {
    const s = Math.max(1, Math.round(ms / 1000));
    if (s < 60)
        return s + "s";
    const m = Math.floor(s / 60);
    if (m < 60)
        return m + "m " + (s % 60) + "s";
    return Math.floor(m / 60) + "h " + (m % 60) + "m";
}

// The running clock of a turn: "0:42", "12:05", "1:02:09".
function clock(ms) {
    const s = Math.max(0, Math.floor(ms / 1000));
    const two = n => (n < 10 ? "0" : "") + n;
    const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
    return (h > 0 ? h + ":" + two(m) : m) + ":" + two(s % 60);
}

// The prompt card's title: "Codex wants to run a command", "Claude Code asks".
function promptTitle(p, provider) {
    switch (p.kind) {
    case "question":
        return provider + " asks";
    case "command":
        return provider + " wants to run a command";
    case "edit":
        return provider + " wants to edit a file";
    case "read":
        return provider + " wants to read a file";
    case "fetch":
        return provider + " wants to open a page";
    case "search":
        return provider + " wants to search";
    case "plan":
        return provider + " has a plan";
    case "mode":
        return provider + " wants to change mode";
    default:
        return provider + " wants to use " + (p.title || p.name || "a tool");
    }
}

// The waiting row's line: what it wants, or its first question.
function promptLine(p) {
    if (!p)
        return "Waiting for you";
    if (p.kind === "question")
        return p.questions.length > 0 ? p.questions[0].text : "Has a question";
    if (p.kind === "command")
        return "Wants to run " + p.detail;
    if (p.kind === "plan")
        return "Has a plan to review";
    return p.detail !== "" ? "Wants to use " + p.detail : "Wants your permission";
}

// The receipt after a prompt ends: "Allowed", "Answered in Paseo".
function receipt(outcome, by) {
    const text = {
        allowed: "Allowed",
        always: "Always allowed",
        denied: "Denied",
        answered: "Answered",
        gone: "Done"
    }[outcome] ?? "Done";
    return by === "paseo" ? text + " in Paseo" : text;
}
