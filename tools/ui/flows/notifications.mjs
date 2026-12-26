// The notification history: Clear all empties it and Undo brings every row back.
import { sleep } from "../lib/run.mjs";

const SCREEN = "DP-2";

function expect(ok, message) {
  if (!ok) throw new Error(message);
}

export const notificationFlow = {
  name: "flow-notification-clear-all",
  async run(sb) {
    for (const n of [1, 2, 3]) sb.ipc("isladevnotif", "notify", "Mail", `Mail ${n}`, "Body");
    await sleep(1200);
    const hub = () => sb.json("isladevpanel", "hub", SCREEN);
    const count = () =>
      Number((hub().sections.find((s) => s.startsWith("notifications")) || "notifications:0").split(":")[1]);
    const before = count();
    expect(before >= 1, `the notifications did not arrive in the history (${before})`);
    sb.ipc("isladevpanel", "clearUndoable");
    await sleep(600);
    expect(count() <= 1, `Clear all left ${count()} notification rows`);
    sb.ipc("isladevpanel", "undoClear");
    await sleep(600);
    expect(count() === before, `Undo brought back ${count()} of ${before} rows`);
    sb.ipc("isladevpanel", "clearHistory");
    await sleep(600);
    expect(count() <= 1, `the final Clear all left ${count()} notification rows`);
  },
};
