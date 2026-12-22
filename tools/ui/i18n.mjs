// The translation layer's UI checks (docs/i18n/README.md): the Control center pages in pt-BR, and a live language change and back.
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import { distance } from "./lib/golden.mjs";
import { until, sleep } from "./lib/run.mjs";
import { WINDOW } from "./states.mjs";

const SCREEN = "DP-2";
const GOLDENS = fileURLToPath(new URL("goldens/shell/", import.meta.url));
const CUSTOM = [1420, 446]; // the schedule's Custom segment
const PAGES = ["front", "network", "bluetooth", "sound", "display", "power"];

const language = (sb, code) => sb.ipc("isladevstate", "setPref", "language", code);
const open = (sb, page) => sb.ipc("isladevpanel", "control", SCREEN, page);
const inPortuguese = (name, setup) => ({ name, async setup({ sb }) {
  language(sb, "pt_BR");
  setup(sb);
}, settle: 2500 });

// Opens a surface in pt-BR and types into it once it has the keyboard.
const typed = (name, show, text) => ({ name, async setup({ sb }) {
  language(sb, "pt_BR");
  show(sb);
  await sleep(1500);
  sb.sb("type", text);
}, settle: 2500 });

// The Features map, with nothing new on it: its own look marks everything seen,
// so it is closed again and the mark cleared for the states that follow.
const seen = (sb, date) => sb.ipc("isladevstate", "setPref", "guideSeen", JSON.stringify(date));
const showMap = (sb) => {
  seen(sb, "2999-01-01");
  sb.ipc("isla-guide", "toggle");
};
const onTheMap = (state) => ({ ...state, teardown({ sb }) {
  sb.ipc("isla-guide", "close");
  seen(sb, "");
} });

export const I18N_STATES = [
  ...PAGES.map((page) => inPortuguese(`pt-br-control-${page}`, (sb) => open(sb, page))),
  // The narrowest buttons (Suspender) at the largest text size.
  inPortuguese("pt-br-control-power-large", (sb) => {
    sb.ipc("isladevstate", "setPref", "textScale", "1.6");
    open(sb, "power");
  }),
  // The language row is the page's last card: scroll the content down to it.
  { ...inPortuguese("pt-br-settings-island", (sb) => sb.ipc("isla-settings", "open", "island")),
    async setup({ sb }) {
      language(sb, "pt_BR");
      sb.ipc("isla-settings", "open", "island");
      await sleep(2000);
      sb.sb("move", 1400, 450);
      sb.sb("scroll", 3000);
    } },
  inPortuguese("pt-br-launcher", (sb) => sb.ipc("isla", "openLauncher")),
  typed("pt-br-launcher-results", (sb) => sb.ipc("isla", "openLauncher"), "grav"),
  inPortuguese("pt-br-clipboard", (sb) => sb.ipc("isla", "toggleClipboard")),
  onTheMap(inPortuguese("pt-br-features", showMap)),
  onTheMap(typed("pt-br-features-search", showMap, "not")),
  inPortuguese("pt-br-notifications", (sb) => {
    // Earlier states leave their notifications in the history.
    sb.ipc("isladevnotif", "inboxFill", "0");
    sb.ipc("isladevnotif", "pendingFill", "3");
    sb.ipc("isladevpanel", "open", SCREEN, "notifications");
  }),
];

// Filled rows, shot in a sandbox of their own with the fake BlueZ and NetworkManager.
const BT = [["Fones de ouvido sem fio da sala", "--kind", "headphones", "--paired", "--connected", "--battery", "40"],
  ["Teclado sem fio", "--kind", "keyboard", "--paired"]];

export const I18N_FAKE_STATES = [
  inPortuguese("pt-br-filled-bluetooth", (sb) => {
    for (const device of BT) sb.sb("fake", "bt", "add", ...device);
    open(sb, "bluetooth");
  }),
  inPortuguese("pt-br-filled-network", (sb) => open(sb, "network")),
  // Custom times, then off: the state line reads the same at any hour.
  { name: "pt-br-filled-schedule", async setup({ sb }) {
    language(sb, "pt_BR");
    open(sb, "display");
    await sleep(2000);
    sb.sb("move", ...CUSTOM);
    sb.sb("click");
    await sleep(500);
    sb.ipc("isla-night", "off");
    sb.sb("move", 2400, 1350);
  }, settle: 2500 },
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
    // Goldens match only the maintainer's machine: CI sets ISLA_UI_GOLDENS=skip.
    if (process.env.ISLA_UI_GOLDENS !== "skip") {
      await looks(sb, join(GOLDENS, "pt-br-control-front.png"), 0.8,
        "the open Control center does not read as its pt-BR golden");
    }
    language(sb, "system");
    await looks(sb, english, 0.1, "going back to System did not bring the English text back");
  } },
];
