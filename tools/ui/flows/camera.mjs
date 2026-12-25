// The floating camera end to end, without a camera: it opens as a window of its own in the corner, takes a shape and a size from the corner, remembers its place and closes.
import { until, sleep } from "../lib/run.mjs";

const RULE =
  'hl.window_rule({ match = { title = "^Isla camera$" }, float = true, pin = true, no_anim = true, border_size = 0 })';

function expect(ok, message) {
  if (!ok) throw new Error(message);
}

const call = (sb, ...args) => sb.ipc("isla-camera", ...args);
const windowOf = (sb) => JSON.parse(sb.sb("hyprctl", "clients", "-j").out).find((c) => c.title === "Isla camera");

/** Waits until the camera's window is at `at` with `size`. */
async function sits(sb, at, size, message) {
  let last = null;
  const same = (a, b) => a && a.every((v, i) => Math.abs(v - b[i]) <= 1);
  const ok = await until(() => ((last = windowOf(sb)), last && same(last.at, at) && same(last.size, size)), 5000, 150);
  expect(ok, `${message} (at ${last?.at} size ${last?.size})`);
}

export const cameraFlow = {
  name: "flow-floating-camera",
  async run(sb) {
    sb.sb("hyprctl", "eval", RULE); // modules/hyprland.lua's, which the sandbox lacks
    sb.sb("move", 1280, 700); // DP-2, the monitor it opens on
    await sleep(300);
    call(sb, "toggle");
    await sits(sb, [2296, 1176], [240, 240], "it did not open as a circle in the bottom right corner");
    expect(windowOf(sb).floating && windowOf(sb).pinned, "it is not floating on every workspace");
    call(sb, "set", "shape", "wide");
    await sits(sb, [2109, 1176], [427, 240], "a wide frame did not keep its corner");
    expect(call(sb, "set", "shape", "star") === "bad value", "it took a shape that does not exist");
    call(sb, "toggle");
    expect(await until(() => !windowOf(sb), 3000, 150), "it did not close");
    call(sb, "open");
    await sits(sb, [2109, 1176], [427, 240], "it did not come back where it was");
    call(sb, "close");
    expect(await until(() => !windowOf(sb), 3000, 150), "it did not close again");
    call(sb, "set", "shape", "tall");
    call(sb, "open");
    await sits(sb, [2296, 1096], [240, 320], "a shape set while it was closed lost its corner");
    call(sb, "close");
    expect(await until(() => !windowOf(sb), 3000, 150), "it did not close a third time");
    call(sb, "open");
    call(sb, "set", "shape", "square");
    await sits(sb, [2296, 1176], [240, 240], "a shape set while it opened was lost");
    call(sb, "close");
  },
};
