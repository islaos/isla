// The hover scroll bars of Settings: nothing at rest or while the wheel scrolls, shown on their own strip, through a drag, gone after leaving.
import { readFileSync } from "node:fs";
import { decode } from "../lib/png.mjs";
import { until, sleep } from "../lib/run.mjs";

// The rails' 16 px strips on DP-2 (layout coordinates): the side list's and the page's.
const RAILS = [
  { name: "side list", x: 1008, over: [900, 300] },
  { name: "page", x: 1763, over: [1300, 450] },
];
const AWAY = [2200, 1200];

/** True once the strip is one flat colour (no bar), or is not, when `shown`. */
async function strip(sb, rail, shown) {
  const file = `${sb.dir}/scrollbar.png`;
  return until(
    () => {
      sb.shot(file, `${rail.x},80 16x380`);
      const pixels = new Uint32Array(Uint8Array.from(decode(readFileSync(file)).data).buffer);
      return pixels.some((p) => p !== pixels[0]) === shown;
    },
    3000,
    200,
  );
}

async function expectStrip(sb, rail, shown, when) {
  const ok = await strip(sb, rail, shown);
  if (!ok) throw new Error(`the ${rail.name} scroll bar ${shown ? "did not show" : "shows"} ${when}`);
}

async function check(sb, rail) {
  sb.sb("move", ...AWAY);
  await expectStrip(sb, rail, false, "at rest");
  sb.sb("move", ...rail.over);
  sb.sb("scroll", 2);
  await sleep(600);
  await expectStrip(sb, rail, false, "while the wheel scrolls the content");
  sb.sb("move", rail.x + 8, 200);
  await expectStrip(sb, rail, true, "with the pointer on its strip");
  sb.sb("press");
  sb.sb("move", rail.x - 300, 300);
  await sleep(600);
  await expectStrip(sb, rail, true, "during a drag off the strip");
  sb.sb("release");
  sb.sb("move", ...AWAY);
  await expectStrip(sb, rail, false, "after the pointer left");
}

export const scrollbarFlow = {
  name: "flow-settings-scrollbar",
  async run(sb) {
    sb.ipc("isla-settings", "open", "features");
    await sleep(1800);
    for (const rail of RAILS) await check(sb, rail);
    sb.ipc("isla-settings", "close");
  },
};
