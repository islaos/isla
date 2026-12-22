// Fails on new hardcoded text in an area marked as translated (tools/i18n/areas.json).
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";
import { untranslated } from "./text-rule.mjs";

function files(path) {
    if (statSync(path).isDirectory())
        return readdirSync(path).sort().flatMap(name => files(join(path, name)));
    return /\.(qml|js)$/.test(path) ? [path] : [];
}

const root = process.argv[2] ?? ".";
const areas = JSON.parse(readFileSync(new URL("areas.json", import.meta.url)));
let count = 0;
for (const file of areas.flatMap(area => files(join(root, area)))) {
    for (const { line, value } of untranslated(readFileSync(file, "utf8"))) {
        count++;
        console.log(`${file}:${line}: "${value}"`);
    }
}
if (count > 0) {
    console.log(`${count} untranslated string(s): wrap them in qsTr (docs/i18n/README.md).`);
    process.exit(1);
}
console.log("No hardcoded text in the translated areas.");
