// Fails when a translation drops or invents a placeholder: placeholder-check.mjs <catalog dir>.
import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { catalogProblems } from "./placeholders.mjs";

const directory = process.argv[2] ?? "packages/isla-native/i18n/catalogs";
const problems = readdirSync(directory)
  .filter((name) => name.endsWith(".ts"))
  .sort()
  .flatMap((name) =>
    catalogProblems(readFileSync(join(directory, name), "utf8"), { needsPlurals: name === "isla_en.ts" }).map(
      (problem) => `${name}: ${problem}`,
    ),
  );
if (problems.length > 0) {
  console.log(problems.join("\n"));
  process.exit(1);
}
console.log("Every translation keeps its placeholders.");
