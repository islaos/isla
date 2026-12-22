// The translation layer's UI checks (docs/i18n.md): the Control center pages in pt-BR, and a live language change and back.
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { distance } from "./lib/golden.mjs";
import { until, sleep } from "./lib/run.mjs";
import { WINDOW } from "./states.mjs";

const SCREEN = "DP-2";
const GOLDENS = fileURLToPath(new URL("goldens/shell/", import.meta.url));
const PAGES = ["front", "network", "bluetooth", "sound", "display", "power"];

const language = (sb, code) => sb.ipc("isladevstate", "setPref", "language", code);
const open = (sb, page) => sb.ipc("isladevpanel", "control", SCREEN, page);
const inPortuguese = (name, setup) => ({ name, async setup({ sb }) {
  language(sb, "pt_BR");
  setup(sb);
}, settle: 2500 });

export const I18N_STATES = [
  ...PAGES.map((page) => inPortuguese(`pt-br-control-${page}`, (sb) => open(sb, page))),
  // The language row is the page's last card: scroll the content down to it.
  { ...inPortuguese("pt-br-settings-island", (sb) => sb.ipc("isla-settings", "open", "island")),
    async setup({ sb }) {
      language(sb, "pt_BR");
      sb.ipc("isla-settings", "open", "island");
      await sleep(2000);
      sb.sb("move", 1400, 450);
      sb.sb("scroll", 3000);
    } },
];

/** Waits until the screen is within `max` percent of (or, `differs`, further than it from) `reference`. */
async function looks(sb, reference, max, message, differs = false) {
  const shot = join(sb.dir, "i18n-flow.png");
  let percent = null;
  const ok = await until(() => {
    sb.shot(shot, WINDOW);
    percent = distance(shot, reference);
    return percent !== null && (percent > max) === differs;
  }, 8000, 500);
  if (!ok) throw new Error(`${message} (${percent?.toFixed(2)}% differs)`);
}

export const I18N_FLOWS = [
  { name: "flow-language-switch", async run(sb) {
    const english = join(sb.dir, "i18n-english.png");
    open(sb, "front");
    await sleep(2500);
    sb.shot(english, WINDOW);
    language(sb, "pt_BR");
    await looks(sb, english, 0.3, "choosing pt_BR changed no text on the open Control center", true);
    await looks(sb, join(GOLDENS, "pt-br-control-front.png"), 0.8,
      "the open Control center does not read as its pt-BR golden");
    language(sb, "system");
    await looks(sb, english, 0.1, "going back to System did not bring the English text back");
  } },
];
