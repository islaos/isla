// Home's widget grid with real keys: edit mode removes a widget, undoes it, and the change outlives the panel.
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
    sb.sb("key", "Escape");
    sb.ipc("isladevstate", "setPref", "hubLayout", "null");
  },
};
