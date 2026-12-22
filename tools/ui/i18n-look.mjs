// What the language checks share: choosing a language and waiting for the screen to read a certain way.
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { distance } from "./lib/golden.mjs";
import { until } from "./lib/run.mjs";
import { WINDOW } from "./states.mjs";

const GOLDENS = fileURLToPath(new URL("goldens/shell/", import.meta.url));

export const language = (sb, code) => sb.ipc("isladevstate", "setPref", "language", code);

/** Waits until the screen is within `max` percent of (or, `differs`, further than it from) `reference`. */
export async function looks(sb, reference, max, message, differs = false) {
  const shot = join(sb.dir, "i18n-flow.png");
  let percent = null;
  const ok = await until(() => {
    sb.shot(shot, WINDOW);
    percent = distance(shot, reference);
    return percent !== null && (percent > max) === differs;
  }, 8000, 500);
  if (!ok) throw new Error(`${message} (${percent?.toFixed(2)}% differs)`);
}

// Goldens match only the maintainer's machine: CI sets ISLA_UI_GOLDENS=skip.
export async function golden(sb, name, message) {
  if (process.env.ISLA_UI_GOLDENS !== "skip") await looks(sb, join(GOLDENS, `${name}.png`), 0.8, message);
}
