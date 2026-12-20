// The drifts drift-check.mjs reports: binds, IPC functions, actions and glyphs the registry and the shell disagree on.
import { BIND_FILES, combo } from "./drift-binds.mjs";
import { BIND_EXCLUSIONS, IPC_EXCLUSIONS } from "./drift-exclusions.mjs";

export const REGISTRY = "shell/services/guide/features.js";
// FeatureActions.qml only exposes the map FeatureMap.qml holds.
export const ACTIONS = "shell/services/guide/FeatureMap.qml";
export const GLYPHS = ["Glyphs", "GlyphsBase", "GlyphsPages"].map(n => `shell/services/state/${n}.qml`);

// The ids of FeatureActions' `actions` map (12 spaces in, a bare or
// quoted key), and Glyphs.qml's keys.
export const ACTION_KEY = new RegExp('^ {12}"?([a-z][\\w-]*)"?:', "gm");

export function actionIds(source) {
    const body = source.slice(source.indexOf("readonly property var actions"));
    return [...body.slice(0, body.indexOf("})")).matchAll(ACTION_KEY)].map(m => m[1]);
}

export function glyphKeys(source) {
    return [...source.matchAll(/readonly property string (\w+):/g)].map(m => m[1]);
}

export function keyProblems(registry, bound) {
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

export function ipcProblems(registry, calls) {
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

export function entryProblems(registry, actions, glyphs) {
    const problems = [];
    const ids = new Set(registry.map(e => e.id));
    for (const e of registry) {
        if (e.opens !== false && !actions.includes(e.id))
            problems.push(`feature "${e.id}" has no action in ${ACTIONS}`);
        if (!glyphs.includes(e.glyph))
            problems.push(`feature "${e.id}" has glyph "${e.glyph}", which none of ${GLYPHS.join(", ")} has`);
    }
    for (const id of actions)
        if (!ids.has(id))
            problems.push(`${ACTIONS} has an action for "${id}", which no feature has`);
    return problems;
}
