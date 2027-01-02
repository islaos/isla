// The example plugin's view on the island, part of the plugins flow.
import assert from "node:assert/strict";
import { sleep, until } from "../lib/run.mjs";

/** Waits for the example's last greeting. */
export async function greeting(sb, expected, message) {
  let last = "";
  const ok = await until(() => (last = sb.ipc("isla-plugins", "run", "hello:last", "")) === expected, 8000, 300);
  assert.ok(ok, `${message} (last greeting "${last}")`);
}

/** The example's view: opened with the keyboard, raised without it, closed by Esc. */
export async function viewFlow(sb) {
  const show = (argument) => sb.ipc("isla-plugins", "run", "hello:show", argument);
  assert.ok(show("") === "greeter", "the view did not open");
  await sleep(900);
  sb.sb("type", "Cid");
  sb.sb("key", "Return");
  await greeting(sb, "HELLO, CID", "the view did not get the keyboard");
  await sleep(900);
  assert.ok(show("raise") === "true", "the view was not raised over a resting island");
  await sleep(900);
  assert.ok(show("raise") === "false", "a raised view was raised again");
  sb.sb("key", "Escape");
  assert.ok(show("") === "greeter", "a raised view took the keyboard, or a toggle closed it");
  await sleep(900);
  sb.sb("key", "Escape");
  await sleep(900);
  assert.ok(show("raise") === "true", "Esc did not close the view");
  sb.ipc("isla", "toggleLauncher");
  sb.ipc("isla", "toggleLauncher");
}
