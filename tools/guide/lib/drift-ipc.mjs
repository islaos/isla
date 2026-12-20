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

// A file's root type name (its first `Name {` line), or "".
function rootType(source) {
    const m = source.match(new RegExp("^([A-Z]\\w*) \\" + OPEN, "m"));
    return m ? m[1] : "";
}

// The target of the IpcHandler a file's root type inherits from, following
// local components (IpcWork extends IpcApps extends IpcShell, an IpcHandler).
function inheritedTarget(type, byName, read) {
    for (let hops = 0; hops < 8 && byName.has(type); hops++) {
        const source = read(byName.get(type));
        const t = source.match(new RegExp(TARGET.source, "m"));
        if (rootType(source) === "IpcHandler")
            return t ? t[1] : "";
        type = rootType(source);
    }
    return "";
}

// The functions a file adds to the handler its blocks inherit: every
// `Name {` block whose local component descends from an `isla` IpcHandler.
function derivedCalls(rel, source, byName, read) {
    const out = [];
    const lines = source.split("\n");
    for (let i = 0; i < lines.length; i++) {
        const m = lines[i].match(new RegExp("^\\s*([A-Z]\\w*) \\" + OPEN + "$"));
        const target = m && byName.has(m[1]) ? inheritedTarget(m[1], byName, read) : "";
        if (!/^isla(-|$)/.test(target))
            continue;
        const h = handlerAt(lines, i);
        out.push(...h.fns.map(fn => ({ call: target + " " + fn.name, where: rel + ":" + fn.line })));
        i = h.end;
    }
    return out;
}

export function ipcCalls(root, read) {
    const files = qmlFiles(root, "shell");
    const byName = new Map(files.map(rel => [rel.split("/").pop().replace(/\.qml$/, ""), rel]));
    const calls = files.flatMap(rel => [...handlerCalls(rel, read(rel)), ...derivedCalls(rel, read(rel), byName, read)]);
    return calls.filter((c, i) => calls.findIndex(o => o.call === c.call) === i);
}
