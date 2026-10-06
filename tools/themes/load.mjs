// Loads the shell's theme modules (QML .pragma library files) into Node, so tools share the shell's derivation.
import { readFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import vm from "node:vm";

const dir = join(dirname(fileURLToPath(import.meta.url)), "../../shell/services/theme");
const cache = new Map();

// A module's top-level functions and vars as an object; its `.import "x.js"
// as Name` lines become Name bound to the loaded module.
export function load(file) {
    if (cache.has(file))
        return cache.get(file);
    const source = readFileSync(join(dir, file), "utf8");
    const context = {};
    const body = source.split("\n").map(line => {
        const m = /^\.import "([^"]+)" as (\w+)/.exec(line);
        if (m) {
            context[m[2]] = load(m[1]);
            return "";
        }
        return line.startsWith(".pragma") ? "" : line;
    }).join("\n");
    const names = [...body.matchAll(/^(?:function|var|const|let)\s+(\w+)/gm)].map(m => m[1]);
    vm.createContext(context);
    vm.runInContext(`${body}\nthis.__exports = { ${names.join(", ")} };`, context);
    cache.set(file, context.__exports);
    return context.__exports;
}
