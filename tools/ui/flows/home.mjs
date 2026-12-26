// Home's widget grid with real keys and pointer: edits, their undo, what outlives the panel, and a hold that opens nothing.
import { until, sleep } from "../lib/run.mjs";

const SCREEN = "DP-2";

function expect(ok, message) {
  if (!ok) throw new Error(message);
}

/** Sends the keys one by one, then waits until the hub's widgets satisfy `test`. */
async function after(sb, keys, test, message) {
  for (const key of keys) {
    sb.sb("key", key);
    await sleep(350);
  }
  let seen = [];
  const ok = await until(() => test((seen = sb.json("isladevpanel", "hub", SCREEN).glances)), 4000, 150);
  expect(ok, `${message} (${seen.join(" ")})`);
  return seen;
}

/** Holds the calendar widget, taps `keys`, lets go: whatever they did, Home must still be on screen. */
async function hold(sb, ...keys) {
  sb.sb("move", 1150, 115);
  await sleep(300);
  sb.sb("press");
  await sleep(900);
  for (const key of keys) sb.sb("key", key);
  await sleep(300);
  sb.sb("release");
  await sleep(900);
  const { openView } = sb.deck(SCREEN);
  expect(openView === "panel", `releasing a held widget left Home for "${openView}"`);
}

/** Press and hold enters edit mode with that widget; the release opens nothing, after Esc either. */
async function holdOpensNothing(sb) {
  await hold(sb, "Escape");
  await hold(sb);
  await after(sb, ["Delete"], (ids) => !ids.includes("calendar"), "the hold did not start edit mode on the widget");
  await after(sb, ["z", "Escape"], (ids) => ids.includes("calendar"), "Z did not bring the held widget back");
}

/** The apps are a stop of the keyboard's own, and edit mode forgets the button it was left on. */
async function keysReachAll(sb) {
  const sections = sb.json("isladevpanel", "hub", SCREEN).sections;
  expect(
    sections.some((s) => /^apps:[1-9]/.test(s)),
    `the keys cannot reach the apps (${sections.join(" ")})`,
  );
  // Shift+Tab twice lands on Add widget; the next edit's Enter must end it, so that Esc closes the hub.
  for (const key of ["e", "shift+Tab", "shift+Tab", "Escape", "e", "Return", "Escape"]) {
    sb.sb("key", key);
    await sleep(350);
  }
  const closed = await until(() => sb.deck(SCREEN).openView !== "panel", 3000, 150);
  expect(closed, "Enter pressed the button an earlier edit was left on");
  await after(sb, ["super+i"], (ids) => ids.length > 0, "the hub did not open again");
}

export const homeFlow = {
  name: "flow-home-edit",
  async run(sb) {
    const laid = await after(sb, ["super+i"], (ids) => ids.length > 0, "the hub opened with no widgets");
    const fewer = (ids) => ids.length === laid.length - 1;
    const same = (ids) => ids.join() === laid.join();
    await after(sb, ["e", "Tab", "Delete"], fewer, "Delete did not remove the selected widget");
    await after(sb, ["z"], same, "Z did not bring it back");
    await after(sb, ["Tab", "Delete", "Escape", "Escape"], fewer, "the second removal did not hold");
    await after(sb, ["super+i"], fewer, "the reopened hub forgot the removal");
    sb.ipc("isladevstate", "setPref", "hubLayout", "null");
    await sleep(600);
    await holdOpensNothing(sb);
    await keysReachAll(sb);
    sb.sb("key", "Escape");
    await sleep(6000); // the removal's Undo note would show in the next flow's shots
    sb.ipc("isladevstate", "setPref", "hubLayout", "null");
  },
};
