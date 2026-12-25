// The shell states the UI checks drive: how to reach each one, where to shoot it, which mock story shows it, which spec numbers it must match.
//
// `region` is relative to DP-2's top-left corner; every state shoots the same
// 1440x900 window centred on the pill (x 560..2000 of 2560), so it lines up with
// a story rendered in a 1440x900 viewport. `spec` is the mock's *.spec.json
// geometry, checked on the deck (isladev deckState: w, h, r).
import { sleep } from "./lib/run.mjs";

export const WINDOW = "560,0 1440x900";
export const VIEWPORT = [1440, 900];

const ipc =
  (target, fn, ...args) =>
  (ctx) =>
    ctx.sb.ipc(target, fn, ...args);
const isla = (fn, ...args) => ipc("isla", fn, ...args);

// The System card on invented numbers, so no golden shows this machine's. Fed once the card
// is up: opening it starts a watch, which the fake then silences.
export async function systemCard({ sb }) {
  sb.ipc("isla-system", "open");
  await sleep(1500);
  sb.ipc("isladevsystem", "fake");
}
const panel = (fn, ...args) => ipc("isladevpanel", fn, ...args);

export const STATES = [
  { name: "pill-rest", story: "isla-pill--rest", spec: { h: 32, r: 16 }, setup: () => {} },
  {
    name: "pill-banner",
    story: "isla-pill--notification",
    spec: { h: 56, r: 26 },
    settle: 1500,
    setup: ipc("isladevnotif", "notify", "Mail", "Hello", "Body text"),
  },
  { name: "hub", story: "shell-hub--full", spec: { w: 420, r: 34 }, setup: isla("toggleHome") },
  { name: "launcher", story: "shell-launcher--suggestions", spec: { w: 580, h: 64 }, setup: isla("openLauncher") },
  {
    name: "control-center",
    story: "settings-control-center--network",
    spec: { w: 420, r: 34 },
    setup: panel("control", "DP-2", "network"),
  },
  { name: "clipboard", story: "shell-launcher--clipboard-empty", spec: { w: 580 }, setup: isla("toggleClipboard") },
  {
    name: "settings",
    story: "settings-app--network",
    spec: { w: 1000, h: 660, r: 28 },
    setup: ipc("isla-settings", "open", "network"),
    settle: 2500,
  },
  {
    name: "files",
    story: "apps-files-browser--home",
    spec: { w: 1040, h: 680, r: 28 },
    setup: isla("openFiles"),
    settle: 3000,
  },
  {
    name: "calendar",
    story: "apps-calendar-app--signed-out",
    spec: { w: 1040, h: 680, r: 28 },
    setup: isla("openCalendar", "DP-2", ""),
    settle: 3000,
  },
  { name: "mail", spec: { w: 1040, h: 680, r: 28 }, setup: isla("openMail", "DP-2", ""), settle: 3000 },
  { name: "system", setup: systemCard, settle: 2000, teardown: ({ sb }) => sb.ipc("isladevsystem", "clear") },
];

/** The reset every state starts from: defaults, dark theme, pointer parked away from the island. */
export function reset(sb) {
  sb.ipc("isladevstate", "reset");
  sb.ipc("isla", "appearance", "dark");
  sb.sb("move", 2400, 1350);
}

/** Geometry the state must have, from `spec`: a list of "w 420 (got 400)" problems. */
export function specProblems(sb, state) {
  const deck = sb.deck("DP-2");
  return Object.entries(state.spec || {})
    .filter(([key, want]) => Math.abs(deck[key] - want) > 0.5)
    .map(([key, want]) => `${key} ${want} (got ${deck[key]})`);
}
