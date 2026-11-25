// Fails when Features' registry (shell/services/guide/features.js) drifts from the shell: a bind or a public IPC function no feature names, a feature's key no bind defines, a feature with no action in FeatureActions.qml or a glyph Glyphs.qml lacks.
//
// Usage: node tools/guide/drift-check.mjs [ROOT] (the flake check
// features-guide runs it, and drift-test.mjs plants each kind of drift).
// It reads the files as text: the binds of modules/hyprland.lua and the
// `''` blocks of modules/home.nix and modules/lock/default.nix, and every
// IpcHandler under shell/ (dev targets aside).
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const BIND_FILES = ["modules/hyprland.lua", "modules/home.nix", "modules/lock/default.nix"];
const REGISTRY = "shell/services/guide/features.js";
const ACTIONS = "shell/services/guide/FeatureActions.qml";
const GLYPHS = "shell/services/state/Glyphs.qml";

// Binds no feature names, on purpose: Alt's release ends the window
// switcher Alt+Tab opened (one feature, keyed by Alt+Tab).
export const BIND_EXCLUSIONS = {
    "ALT, ALT_L": "Alt's release commits the window switcher",
    "ALT SHIFT, ALT_L": "Alt's release commits the window switcher",
    "ALT, ALT_R": "Alt's release commits the window switcher",
    "ALT SHIFT, ALT_R": "Alt's release commits the window switcher"
};

// Public IPC functions no feature names, on purpose. `status` (a query)
// is left out on every target.
export const IPC_EXCLUSIONS = {
    "isla toggleReserve": "a preference with no UI yet, for scripts",
    "isla pickShare": "isla-share-picker's request, the portal's",
    "isla cancelShare": "isla-share-picker's request, the portal's",
    "isla startFiles": "D-Bus activation of the Files core",
    "isla quitWhatsApp": "the web app's status menu Quit",
    "isla quitSlack": "the web app's status menu Quit",
    "isla quitDiscord": "the web app's status menu Quit",
    "isla quitTelegram": "the web app's status menu Quit",
    "isla-ytmusic quit": "the web app's status menu Quit",
    "isla-annotate focusedScreen": "drives an Annotate session from scripts",
    "isla-annotate file": "the screenshot notification's Edit",
    "isla-annotate cancel": "drives an Annotate session from scripts",
    "isla-annotate undo": "drives an Annotate session from scripts",
    "isla-annotate copy": "drives an Annotate session from scripts",
    "isla-annotate done": "drives an Annotate session from scripts",
    "isla-annotate freeze": "drives an Annotate session from scripts",
    "isla-annotate tool": "drives an Annotate session from scripts",
    "isla-annotate crop": "drives an Annotate session from scripts",
    "isla-annotate applyCrop": "drives an Annotate session from scripts",
    "isla-annotate cancelCrop": "drives an Annotate session from scripts",
    "isla-capture cancel": "drives Capture's bar from scripts",
    "isla-switcher commit": "Alt's release, the switcher's own step",
    "isla-switcher cancel": "Esc, the switcher's own step",
    "isla-power get": "a query",
    "isla-theme reapply": "the palette writer's own retry",
    "isla-wallpaper reply": "a helper of the handler",
    "isla-wallpaper unknown": "a helper of the handler"
};

const MOD_ORDER = ["SUPER", "CTRL", "ALT", "SHIFT"];

// "$mainMod SHIFT" and "D" as "SUPER SHIFT, D".
export function combo(mods, key) {
    const set = mods.replace(/\$mainMod/g, "SUPER").toUpperCase().split(/\s+/).filter(m => m !== "");
    set.sort((a, b) => MOD_ORDER.indexOf(a) - MOD_ORDER.indexOf(b));
    return set.join(" ") + ", " + key.trim();
}

function reader(root, overrides) {
    return rel => overrides[rel] ?? readFileSync(join(root, rel), "utf8");
}

// The registry, loaded as QML loads a `.pragma library` file.
export function loadRegistry(source) {
    return new Function(source.replace(".pragma library", "") + "\nreturn all();")();
}

// Every Lua `hl.bind(...)` line: { combo, where }.
export function binds(read) {
    const out = [];
    for (const file of BIND_FILES) {
        read(file).split("\n").forEach((line, i) => {
            const m = line.match(/hl\.bind\(\s*(mainMod\s*\.\.\s*)?["']([^"']+)["']\s*,/);
            if (!m)
                return;
            const raw = (m[1] ? "SUPER" : "") + m[2];
            const parts = raw.split("+").map(s => s.trim()).filter(s => s !== "");
            const key = parts.pop() ?? "";
            const mods = parts.length === 0 && key === "Super_L" ? "SUPER" : parts.join(" ");
            out.push({ combo: combo(mods, key), where: file + ":" + (i + 1) });
        });
    }
    return out;
}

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

// The ids of FeatureActions' `actions` map (12 spaces in, a bare or
// quoted key), and Glyphs.qml's keys.
const ACTION_KEY = new RegExp('^ {12}"?([a-z][\\w-]*)"?:', "gm");

export function actionIds(source) {
    const body = source.slice(source.indexOf("readonly property var actions"));
    return [...body.slice(0, body.indexOf("})")).matchAll(ACTION_KEY)].map(m => m[1]);
}

export function glyphKeys(source) {
    return [...source.matchAll(/readonly property string (\w+):/g)].map(m => m[1]);
}

function keyProblems(registry, bound) {
    const problems = [];
    const named = new Set(registry.flatMap(e => e.keys.map(k => combo(...k.split(",")))));
    for (const b of bound)
        if (!named.has(b.combo) && !(b.combo in BIND_EXCLUSIONS))
            problems.push(`${b.combo} (${b.where}) has no feature: add it to the keys of an entry in ${REGISTRY}`);
    const defined = new Set(bound.map(b => b.combo));
    for (const e of registry)
        for (const k of e.keys)
            if (!defined.has(combo(...k.split(","))))
                problems.push(`feature "${e.id}" names ${k}, which no bind in ${BIND_FILES.join(", ")} defines`);
    return problems;
}

function ipcProblems(registry, calls) {
    const problems = [];
    const named = new Set(registry.flatMap(e => e.ipc));
    for (const c of calls)
        if (!named.has(c.call) && !(c.call in IPC_EXCLUSIONS) && !c.call.endsWith(" status"))
            problems.push(`IPC ${c.call} (${c.where}) has no feature: add it to the ipc of an entry in ${REGISTRY}, or to IPC_EXCLUSIONS with a reason`);
    const defined = new Set(calls.map(c => c.call));
    for (const e of registry)
        for (const c of e.ipc)
            if (!defined.has(c))
                problems.push(`feature "${e.id}" names IPC ${c}, which no IpcHandler defines`);
    return problems;
}

function entryProblems(registry, actions, glyphs) {
    const problems = [];
    const ids = new Set(registry.map(e => e.id));
    for (const e of registry) {
        if (e.opens !== false && !actions.includes(e.id))
            problems.push(`feature "${e.id}" has no action in ${ACTIONS}`);
        if (!glyphs.includes(e.glyph))
            problems.push(`feature "${e.id}" has glyph "${e.glyph}", which ${GLYPHS} lacks`);
    }
    for (const id of actions)
        if (!ids.has(id))
            problems.push(`${ACTIONS} has an action for "${id}", which no feature has`);
    return problems;
}

// Every drift, one line each; [] when the registry and the shell agree.
// `overrides` maps a path under `root` to text read instead of the file.
export function check(root, overrides = {}) {
    const read = reader(root, overrides);
    const registry = loadRegistry(read(REGISTRY));
    return [
        ...keyProblems(registry, binds(read)),
        ...ipcProblems(registry, ipcCalls(root, read)),
        ...entryProblems(registry, actionIds(read(ACTIONS)), glyphKeys(read(GLYPHS)))
    ];
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
    const root = process.argv[2] ?? fileURLToPath(new URL("../..", import.meta.url));
    const problems = check(root);
    for (const p of problems)
        console.error(p);
    if (problems.length > 0) {
        console.error(`features-guide: ${problems.length} drift(s) between the registry and the shell`);
        process.exit(1);
    }
    console.log("features-guide: the registry names every bind and IPC call");
}
