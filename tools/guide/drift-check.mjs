// Fails when Features' registry (shell/services/guide/features.js) drifts from the shell: a bind or a public IPC function no feature names, a feature's key no bind defines, a feature with no action in FeatureMap.qml or a glyph the Glyphs files lack.
//
// Usage: node tools/guide/drift-check.mjs [ROOT] (the flake check
// features-guide runs it, and drift-test.mjs plants each kind of drift).
// It reads the files as text: the binds of modules/hyprland.lua and the
// `''` blocks of modules/home.nix and modules/lock/default.nix, and every
// IpcHandler under shell/ (dev targets aside).
import { readFileSync } from "node:fs";
import { join, posix } from "node:path";
import { fileURLToPath } from "node:url";

import { binds, combo } from "./lib/drift-binds.mjs";
import { BIND_EXCLUSIONS, IPC_EXCLUSIONS } from "./lib/drift-exclusions.mjs";
import { handlerCalls, ipcCalls } from "./lib/drift-ipc.mjs";
import { ACTIONS, GLYPHS, REGISTRY, actionIds, entryProblems, glyphKeys, ipcProblems, keyProblems } from "./lib/drift-problems.mjs";

export { BIND_EXCLUSIONS, IPC_EXCLUSIONS, actionIds, binds, combo, glyphKeys, handlerCalls, ipcCalls };

function reader(root, overrides) {
    return rel => overrides[rel] ?? readFileSync(join(root, rel), "utf8");
}

// Qt's translation globals, answering with the English source.
const QT = { QT_TR_NOOP: s => s, qsTr: s => s, qsTranslate: (context, s) => s };

// A `.import "x.js" as Name` line.
const IMPORT = /^\.import "([^"]+)" as (\w+)\s*$/gm;

// A `.pragma library` file's top-level functions, as an object; its own
// `.import "x.js" as Name` lines load `x.js` beside it the same way.
function loadLibrary(source, dir, read, tail) {
    const { body, libs } = imports(source.replace(".pragma library", ""), dir, read);
    const exported = [...body.matchAll(/^function (\w+)/gm)].map(m => m[1]);
    const ret = tail ?? `return { ${exported.join(", ")} };`;
    const names = Object.keys(QT).concat(libs.map(l => l[0]));
    return new Function(...names, `${body}\n${ret}`)(...Object.values(QT), ...libs.map(l => l[1]));
}

// `source` without its `.import` lines, and the libraries they name, loaded.
function imports(source, dir, read) {
    const libs = [];
    const body = source.replace(IMPORT, (_, file, name) => {
        const path = posix.join(dir, file);
        libs.push([name, loadLibrary(read(path), posix.dirname(path), read)]);
        return "";
    });
    return { body, libs };
}

// The registry, loaded as QML loads a `.pragma library` file; `read` maps a
// repo-relative path to its text (for the files it imports).
export function loadRegistry(source, read = rel => readFileSync(rel, "utf8")) {
    return loadLibrary(source, posix.dirname(REGISTRY), read, "return all();");
}

// Every drift, one line each; [] when the registry and the shell agree.
// `overrides` maps a path under `root` to text read instead of the file.
export function check(root, overrides = {}) {
    const read = reader(root, overrides);
    const registry = loadRegistry(read(REGISTRY), read);
    return [
        ...keyProblems(registry, binds(read)),
        ...ipcProblems(registry, ipcCalls(root, read)),
        ...entryProblems(registry, actionIds(read(ACTIONS)), GLYPHS.flatMap(g => glyphKeys(read(g))))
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
