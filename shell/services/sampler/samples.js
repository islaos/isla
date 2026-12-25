// Applies one isla-system sample (or a forgotten kind) to the Sampler singleton's latest values and graph history.
.import "history.js" as History

// Clears a kind's latest value and its history, for a kind watched again
// after a quiet spell.
function forget(root, kind) {
    switch (kind) {
        case "cpu":
            root.cpu = null;
            root.cpuHistory = History.empty();
            break;
        case "memory":
            root.memory = null;
            root.memoryHistory = History.empty();
            break;
        case "gpu":
            root.gpuNow = null;
            root.gpuHistory = History.empty();
            break;
        case "network":
            root.network = null;
            root.rxHistory = History.empty();
            root.txHistory = History.empty();
            break;
        default:
            root[kind] = null;
    }
}

// Stores the kinds one `sample` event carries and pushes the graphed ones.
function apply(root, m) {
    if (m.cpu) {
        root.cpu = m.cpu;
        root.cpuHistory = History.push(root.cpuHistory, m.cpu.usage);
    }
    if (m.memory) {
        root.memory = m.memory;
        root.memoryHistory = History.push(
            root.memoryHistory,
            m.memory.total > 0 ? (100 * m.memory.used) / m.memory.total : 0
        );
    }
    if (m.gpu !== undefined) {
        root.gpuNow = m.gpu;
        if (m.gpu) root.gpuHistory = History.push(root.gpuHistory, m.gpu.usage ?? 0);
    }
    if (m.network) {
        root.network = m.network;
        root.rxHistory = History.push(root.rxHistory, m.network.rx);
        root.txHistory = History.push(root.txHistory, m.network.tx);
    }
    for (const kind of ["disks", "sensors", "load", "processes"]) if (m[kind] !== undefined) root[kind] = m[kind];
}

// The union of every hold's kinds at the shortest interval. Plain loops:
// QML's engine has no Array.prototype.flatMap.
function union(list) {
    const kinds = {};
    let interval = 10000;
    for (const h of list) {
        for (const kind of h.kinds) kinds[kind] = true;
        interval = Math.min(interval, h.interval);
    }
    return {
        kinds: Object.keys(kinds).sort(),
        interval: interval,
    };
}
