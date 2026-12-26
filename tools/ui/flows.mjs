// Functional micro-interaction flows: real keys and pointer through the sandbox, state read back through the dev IPC.
import { until, sleep } from "./lib/run.mjs";
import { cameraFlow } from "./flows/camera.mjs";
import { expandedFlow, hoverFlow } from "./flows/expanded.mjs";
import { notificationFlow } from "./flows/notifications.mjs";
import { pluginFlow } from "./flows/plugins.mjs";
import { scrollbarFlow } from "./flows/scrollbar.mjs";

export { installBinds } from "./flows/binds.mjs";

const SCREEN = "DP-2";
const PILL = [1280, 16]; // layout coordinates of the resting pill

function expect(ok, message) {
  if (!ok) throw new Error(message);
}

/** Waits until the deck satisfies `test`, else fails with `message` and the last deck seen. */
async function deckIs(sb, test, message, ms = 4000) {
  let last = null;
  const ok = await until(() => ((last = sb.deck(SCREEN)), test(last)), ms, 150);
  expect(ok, `${message} (openView="${last.openView}" ${last.w}x${last.h})`);
}

const closed = (d) => d.openView === "" && d.w !== 580 && d.h <= 64;
const launcher = (d) => d.w === 580 && d.h < 100;
const clipboard = (d) => d.w === 580 && d.h > 100;
const panel = (d) => d.openView === "panel";
const control = (d) => d.openView === "control";

async function key(sb, combo, pause = 400) {
  sb.sb("key", combo);
  await sleep(pause);
}

export const FLOWS = [
  {
    name: "flow-esc-one-layer",
    async run(sb) {
      await key(sb, "super+i");
      await deckIs(sb, panel, "Super+I did not open the hub");
      sb.ipc("isladevpanel", "control", SCREEN, "network");
      await deckIs(sb, control, "the Control center did not open over the hub");
      await key(sb, "Escape");
      await deckIs(sb, panel, "Esc did not close only the Control center");
      await key(sb, "Escape");
      await deckIs(sb, closed, "the second Esc did not close the hub");
    },
  },
  {
    name: "flow-super-tap-launcher",
    async run(sb) {
      await key(sb, "super");
      await deckIs(sb, launcher, "a Super tap did not open the launcher");
      await key(sb, "Escape");
      await deckIs(sb, closed, "Esc did not close the launcher");
    },
  },
  {
    name: "flow-super-shortcuts",
    async run(sb) {
      for (const [combo, test, what] of [
        ["super+i", panel, "the hub"],
        ["super+c", control, "the Control center"],
        ["super+v", clipboard, "the clipboard"],
      ]) {
        await key(sb, combo);
        await deckIs(sb, test, `${combo} did not open ${what}`);
        await key(sb, "Escape");
        await deckIs(sb, closed, `Esc did not close ${what}`);
      }
    },
  },
  {
    name: "flow-super-grave-overview",
    async run(sb) {
      const shown = () => sb.json("isla-overview", "status").shown;
      await key(sb, "super+grave", 800);
      expect(shown(), "Super+` did not open the workspace overview");
      await key(sb, "Escape", 800);
      expect(!shown(), "Esc did not close the workspace overview");
    },
  },
  {
    name: "flow-right-click-pill-menu",
    async run(sb) {
      sb.sb("move", ...PILL);
      await sleep(500);
      sb.sb("click", "right");
      await deckIs(sb, (d) => d.menu !== "", "a right click on the pill did not open the glance menu");
      await key(sb, "Escape");
      await deckIs(sb, (d) => d.menu === "", "Esc did not close the glance menu");
    },
  },
  hoverFlow,
  notificationFlow,
  cameraFlow,
  expandedFlow,
  pluginFlow,
  scrollbarFlow,
];
