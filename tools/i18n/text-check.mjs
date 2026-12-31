// Fails on hardcoded text in the shell, except in the paths of tools/i18n/skipped.json: dev tools, demo names, code for web pages.
import { lstatSync, readFileSync, readdirSync } from "node:fs";
import { join, relative } from "node:path";
import { untranslated } from "./text-rule.mjs";

function files(path) {
  if (lstatSync(path).isDirectory())
    return readdirSync(path)
      .sort()
      .flatMap((name) => files(join(path, name)));
  return /\.(qml|js)$/.test(path) ? [path] : [];
}

const root = process.argv[2] ?? ".";
const skipped = JSON.parse(readFileSync(new URL("skipped.json", import.meta.url)));
const isSkipped = (file) => skipped.some((path) => `${relative(root, file)}/`.startsWith(`${path}/`));
let count = 0;
for (const file of files(join(root, "shell")).filter((name) => !isSkipped(name))) {
  for (const { line, value } of untranslated(readFileSync(file, "utf8"))) {
    count++;
    console.log(`${file}:${line}: "${value}"`);
  }
}
if (count > 0) {
  console.log(
    `${count} untranslated string(s): give them a key in packages/isla-native/i18n/text (docs/i18n/README.md).`,
  );
  process.exit(1);
}
console.log("No hardcoded text in the shell.");
