#!/usr/bin/env node
// Starts WhatsApp Web in a dedicated Chrome profile with the island
// extension loaded, then stays alive as the owner of Chrome's DevTools pipe.
//
// Branded Chrome ignores --load-extension since 137. The supported
// replacement is the DevTools Extensions domain, which only answers over
// --remote-debugging-pipe together with --enable-unsafe-extension-debugging.
// A pipe (fds 3 and 4) is reachable only by this process, unlike a TCP
// debugging port that any local program could drive.
//
// Extensions loaded this way are not persisted, so every Chrome start goes
// through here. The palette in $XDG_CONFIG_HOME/isla/colors.json
// is pushed into the extension's storage at start and on every change.
//
// Usage: isla-whatsapp.mjs           start (or raise the existing window)
// Env:   WA_ISLA_CHROME              browser binary (google-chrome-stable)
//        WA_ISLA_EXTENSION           extension dir (./extension)
//        WA_ISLA_PROFILE             user data dir
//                                      ($XDG_DATA_HOME/isla-whatsapp/chrome)

import { spawn, spawnSync } from "node:child_process";
import { existsSync, mkdirSync, readFileSync, readlinkSync, watch } from "node:fs";
import { homedir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const URL_APP = "https://web.whatsapp.com/";
// The profile directory name ends up in the Wayland app_id:
// chrome-web.whatsapp.com__-<name>. "Default" would collide with the
// WhatsApp app of the main Chrome profile.
const PROFILE_NAME = "Isla";

const home = homedir();
const dataHome = process.env.XDG_DATA_HOME || join(home, ".local/share");
const configHome = process.env.XDG_CONFIG_HOME || join(home, ".config");
const chrome = process.env.WA_ISLA_CHROME || "google-chrome-stable";
const extensionDir = process.env.WA_ISLA_EXTENSION
  || join(dirname(fileURLToPath(import.meta.url)), "extension");
const userDataDir = process.env.WA_ISLA_PROFILE || join(dataHome, "isla-whatsapp/chrome");
const colorsFile = join(configHome, "isla/colors.json");

const baseArgs = [
  `--user-data-dir=${userDataDir}`,
  `--profile-directory=${PROFILE_NAME}`,
  "--no-first-run",
  "--no-default-browser-check",
  "--force-dark-mode",
  // Chrome's "auto" platform reads XDG_SESSION_TYPE, which a keybind or a
  // user service may not carry; without it Chrome falls back to X11.
  "--ozone-platform=wayland",
];

// Chrome's singleton lock is a symlink to "<host>-<pid>"; a live pid means
// another start of this script already owns the browser.
function runningPid() {
  try {
    const pid = Number(readlinkSync(join(userDataDir, "SingletonLock")).split("-").pop());
    process.kill(pid, 0);
    return pid;
  } catch {
    return 0;
  }
}

function openAppWindow() {
  // A second invocation on the same user data dir hands the URL to the
  // running browser and exits.
  spawnSync(chrome, [...baseArgs, `--app=${URL_APP}`], { stdio: "ignore" });
}

if (runningPid()) {
  openAppWindow();
  process.exit(0);
}

mkdirSync(userDataDir, { recursive: true });

const browser = spawn(chrome, [
  ...baseArgs,
  "--remote-debugging-pipe",
  "--enable-unsafe-extension-debugging",
  "--no-startup-window",
], { stdio: ["ignore", "ignore", "inherit", "pipe", "pipe"] });

const toBrowser = browser.stdio[3];
const fromBrowser = browser.stdio[4];
const pending = new Map();
let nextId = 0;
let buffer = "";

fromBrowser.on("data", (chunk) => {
  buffer += chunk.toString();
  let end;
  while ((end = buffer.indexOf("\0")) >= 0) {
    const message = JSON.parse(buffer.slice(0, end));
    buffer = buffer.slice(end + 1);
    const resolve = pending.get(message.id);
    if (resolve) {
      pending.delete(message.id);
      resolve(message);
    }
  }
});
// Writes fail with EPIPE once Chrome is gone; the exit handler below ends us.
toBrowser.on("error", () => {});
fromBrowser.on("error", () => {});
browser.on("exit", (code) => process.exit(code ?? 0));

function send(method, params = {}, sessionId = undefined) {
  return new Promise((resolve, reject) => {
    const id = ++nextId;
    pending.set(id, (message) => (message.error
      ? reject(new Error(`${method}: ${message.error.message}`))
      : resolve(message.result)));
    toBrowser.write(JSON.stringify({ id, method, params, sessionId }) + "\0");
  });
}

const sleep = (ms) => new Promise((resolve) => setTimeout(resolve, ms));

function readColors() {
  try {
    return JSON.parse(readFileSync(colorsFile, "utf8"));
  } catch {
    return null;
  }
}

let extensionId = "";
let workerSession = "";

// Extensions.setStorageItems only answers on a session attached to one of
// the extension's own targets. The extension's service worker is that
// target; while this session stays attached Chrome does not idle it out.
async function attachWorker() {
  const prefix = `chrome-extension://${extensionId}/`;
  for (let tries = 0; tries < 50; tries++) {
    const { targetInfos } = await send("Target.getTargets");
    const worker = targetInfos.find((t) => t.type === "service_worker" && t.url.startsWith(prefix));
    if (worker) {
      ({ sessionId: workerSession } = await send("Target.attachToTarget",
        { targetId: worker.targetId, flatten: true }));
      return;
    }
    await sleep(100);
  }
  throw new Error("extension service worker did not start");
}

async function pushColors() {
  const colors = readColors();
  if (!colors || !extensionId) return;
  // Right after a load the worker target exists a moment before Chrome
  // registers the extension with it ("Extension not found"): retry briefly.
  const write = async () => {
    for (let tries = 1; ; tries++) {
      try {
        return await send("Extensions.setStorageItems",
          { id: extensionId, storageArea: "local", values: { colors } }, workerSession);
      } catch (error) {
        if (tries >= 20 || !/Extension not found/.test(error.message)) throw error;
        await sleep(100);
      }
    }
  };
  try {
    if (!workerSession) await attachWorker();
    await write();
  } catch {
    // The worker went away (Chrome restarted it, or a crash). Reloading the
    // extension starts it again; open pages keep their injected CSS.
    try {
      ({ id: extensionId } = await send("Extensions.loadUnpacked", { path: extensionDir }));
      await attachWorker();
      await write();
    } catch (error) {
      console.error(`isla-whatsapp: ${error.message}`);
    }
  }
}

try {
  ({ id: extensionId } = await send("Extensions.loadUnpacked", { path: extensionDir }));
  await pushColors();
} catch (error) {
  // Without the extension WhatsApp still works, just unstyled.
  console.error(`isla-whatsapp: ${error.message}`);
}

openAppWindow();

// Noctalia rewrites colors.json on theme changes. Watch the directory:
// the file is replaced by rename, which drops a watch on the file itself.
if (existsSync(dirname(colorsFile))) {
  let timer;
  watch(dirname(colorsFile), (_event, name) => {
    if (name !== "colors.json") return;
    clearTimeout(timer);
    timer = setTimeout(pushColors, 200);
  });
}
