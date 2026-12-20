// The IPC functions drift-check.mjs reads: every IpcHandler under shell/ (dev targets aside), as "target fn".
import { readdirSync } from "node:fs";
import { join } from "node:path";

function qmlFiles(root, dir) {
    const out = [];
    for (const entry of readdirSync(join(root, dir), { withFileTypes: true })) {
        const rel = join(dir, entry.name);
        if (entry.isDirectory() && rel !== "shell/dev")
            out.push(...qmlFiles(root, rel));
        else if (entry.name.endsWith(".qml"))
            out.push(rel);
    }
    return out;
}

const OPEN = "{";
const CLOSE = "}";
// A handler's `target: "isla-x"` line and a function's first line.
const TARGET = new RegExp('^\\s*target:\\s*"([^"]+)"');
const FUNCTION = /^\s*function (\w+)\(/;

function depthOf(line) {
    return line.split(OPEN).length - line.split(CLOSE).length;
}

// One handler's block from line `i`: its target, its functions (name and
// 1-based line) and the line it ends on.
function handlerAt(lines, i) {
    let depth = 0;
    let target = "";
    const fns = [];
    let j = i;
    for (; j < lines.length; j++) {
        const t = depth === 1 && lines[j].match(TARGET);
        const f = depth === 1 && lines[j].match(FUNCTION);
        if (t)
            target = t[1];
        if (f)
            fns.push({ name: f[1], line: j + 1 });
        depth += depthOf(lines[j]);
        if (depth <= 0 && j > i)
            break;
    }
    return { target, fns, end: j };
}

// The functions of one file's IpcHandlers: [{ call, where }], "target fn".
export function handlerCalls(rel, source) {
    const out = [];
    const lines = source.split("\n");
    for (let i = 0; i < lines.length; i++) {
        if (!lines[i].includes("IpcHandler " + OPEN))
            continue;
        const h = handlerAt(lines, i);
        if (/^isla(-|$)/.test(h.target))
            out.push(...h.fns.map(fn => ({ call: h.target + " " + fn.name, where: rel + ":" + fn.line })));
        i = h.end;
    }
    return out;
}

export function ipcCalls(root, read) {
    return qmlFiles(root, "shell").flatMap(rel => handlerCalls(rel, read(rel)));
}
