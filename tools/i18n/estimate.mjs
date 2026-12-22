// Roughly how much text each area still writes outside the translation layer: node tools/i18n/estimate.mjs.
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { untranslated } from "./text-rule.mjs";

function files(directory) {
    return readdirSync(directory, { withFileTypes: true }).flatMap(entry => {
        const path = join(directory, entry.name);
        // The web apps' injected scripts and the dev hooks show no shell text.
        if (entry.isDirectory())
            return ["web", "dev"].includes(entry.name) ? [] : files(path);
        return /\.(qml|js)$/.test(path) ? [path] : [];
    });
}

const counts = new Map();
for (const file of files("shell")) {
    const parts = file.split("/");
    const area = parts.slice(0, ["apps", "services"].includes(parts[1]) && parts.length > 3 ? 3 : 2).join("/");
    const found = untranslated(readFileSync(file, "utf8")).length;
    counts.set(area, (counts.get(area) ?? 0) + found);
}
for (const [area, count] of [...counts].sort((a, b) => b[1] - a[1])) {
    if (count > 0)
        console.log(`${String(count).padStart(5)}  ${area}`);
}
