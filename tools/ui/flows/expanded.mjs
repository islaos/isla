// The expanded Home end to end: hover growing the pill only when asked to, what plays leaving the pill by IPC, and a plugin's module that a disable skips and a re-enable brings back.
import { until, sleep } from "../lib/run.mjs";
import { cli } from "./plugins.mjs";

const SCREEN = "DP-2";
const PILL = [1280, 16]; // layout coordinates of the resting pill

function expect(ok, message) {
  if (!ok) throw new Error(message);
}

/** Waits until the pill's width passes `test`, and returns it. */
async function width(sb, test, message) {
  let w = 0;
  const ok = await until(() => test((w = sb.deck(SCREEN).w)), 8000, 300);
  expect(ok, `${message} (width ${w})`);
  await sleep(600);
  return sb.deck(SCREEN).w;
}

function pin(sb, modules) {
  sb.ipc("isladevstate", "setPref", "expandWith", modules);
  sb.ipc("isladevstate", "setPref", "pinned", "true");
}

async function hidePlaying(sb) {
  pin(sb, "clock media");
  await sleep(1500);
  const clock = sb.deck(SCREEN).w;
  sb.ipc("isladevmedia", "play", "A very long title that would not fit the expanded pill", "Someone");
  const named = await width(sb, (w) => w > clock + 100, "the media module did not show");
  sb.ipc("isla", "toggleShowPlaying");
  await width(sb, (w) => w < named - 80, "the pill kept naming what plays");
  sb.ipc("isla", "toggleShowPlaying");
  await width(sb, (w) => w > named - 4, "the title did not come back");
  sb.ipc("isladevmedia", "stop");
}

async function pluginModule(sb) {
  pin(sb, "clock");
  await sleep(1500);
  const alone = sb.deck(SCREEN).w;
  cli(sb, "install", new URL("../../../examples/plugins/hello", import.meta.url).pathname);
  cli(sb, "enable", "hello");
  pin(sb, "clock hello/greeting");
  const both = await width(sb, (w) => w > alone + 20, "the plugin's module did not show");
  cli(sb, "disable", "hello");
  await width(sb, (w) => w < alone + 4, "a disabled plugin's module stayed");
  cli(sb, "enable", "hello");
  await width(sb, (w) => w > both - 4, "the saved module did not come back");
  cli(sb, "remove", "hello");
}

export const hoverFlow = {
  name: "flow-hover-does-not-expand",
  async run(sb) {
    sb.sb("move", ...PILL);
    await sleep(1800);
    const rest = sb.deck(SCREEN);
    expect(rest.h === 32 && rest.openView === "", `hover expanded the pill by default (${rest.w}x${rest.h})`);
    sb.sb("move", 2400, 1350);
    await sleep(1500);
    sb.ipc("isladevstate", "setPref", "hover", "expand");
    // The date is always there; the default event and weather may not be, and the clock alone is as wide as the resting pill.
    sb.ipc("isladevstate", "setPref", "expandWith", "clock date");
    sb.sb("move", ...PILL);
    const grew = (d) => d.openView === "panel" || d.h > 32 || d.w > rest.w + 20;
    const ok = await until(() => grew(sb.deck(SCREEN)), 4000, 150);
    expect(ok, "with hover=expand the pill did not grow (the positive control)");
  },
};

export const expandedFlow = {
  name: "flow-expanded-pill",
  async run(sb) {
    await hidePlaying(sb);
    await pluginModule(sb);
  },
};
