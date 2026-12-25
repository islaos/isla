// The plugin system end to end: install the example with the CLI, enable it, use its glance, launcher result and setting, break it, remove it.
import { readFileSync, readdirSync, readlinkSync, realpathSync, writeFileSync } from "node:fs";
import { run, until, sleep } from "../lib/run.mjs";

const SCREEN = "DP-2";

function expect(ok, message) {
  if (!ok) throw new Error(message);
}

/** isla-plugin against the sandbox's folders; fails on a non zero exit. */
export function cli(sb, ...args) {
  const env = {
    ...process.env,
    XDG_CONFIG_HOME: `${sb.dir}/config`,
    XDG_STATE_HOME: `${sb.dir}/state`,
    XDG_DATA_HOME: `${sb.dir}/data`,
  };
  const done = run(process.env.ISLA_PLUGIN_BIN || "isla-plugin", args, { env });
  expect(done.code === 0, `isla-plugin ${args.join(" ")}: ${done.err}`);
  return done.out;
}

/** The processes (guard and helper) running from the plugin folder `id`. */
function processes(sb, id) {
  const folder = realpathSync(`${sb.dir}/config/isla/plugins/${id}`);
  return readdirSync("/proc").filter((pid) => {
    try {
      return readlinkSync(`/proc/${pid}/cwd`) === folder;
    } catch {
      return false;
    }
  });
}

/** Waits for the shell's plugin states, `{ id: failure }`, to pass `test`. */
async function states(sb, test, message) {
  let last = "";
  const read = () => Object.fromEntries(sb.json("isla-plugins", "status").map((p) => [p.id, p.failure]));
  const ok = await until(() => test((last = read())), 15000, 300);
  expect(ok, `${message} (${JSON.stringify(last)})`);
}

async function greeting(sb, expected, message) {
  let last = "";
  const ok = await until(() => (last = sb.ipc("isla-plugins", "run", "hello:last", "")) === expected, 8000, 300);
  expect(ok, `${message} (last greeting "${last}")`);
}

async function use(sb) {
  cli(sb, "install", new URL("../../../examples/plugins/hello", import.meta.url).pathname);
  await sleep(800);
  expect(sb.ipc("isla-plugins", "status") === "[]", "an installed plugin ran before it was enabled");
  cli(sb, "enable", "hello");
  await states(sb, (s) => s.hello === "", "the enabled plugin did not load");

  sb.ipc("isladevpanel", "tile", SCREEN, "hello/greeting");
  expect(await until(() => sb.deck(SCREEN).openKey === "hello/greeting", 4000, 150), "its glance did not open");
  sb.ipc("isladevpanel", "close", SCREEN);
  await sleep(600);

  sb.ipc("isla", "openLauncher");
  await sleep(600);
  sb.sb("type", "hello Ada");
  await sleep(600);
  sb.sb("key", "Return");
  await greeting(sb, "Hello, Ada", "the launcher result did not reach the helper");

  cli(sb, "set", "hello", "loud", "true");
  await sleep(1500);
  sb.ipc("isla-plugins", "run", "hello:greet", "Bob");
  await greeting(sb, "HELLO, BOB", "the changed setting did not reach the helper");
}

/** A flooding helper and QML that does not compile: both marked, shell alive. */
async function breakIt(sb) {
  cli(sb, "set", "hello", "misbehave", "flood");
  await states(sb, (s) => s.hello?.includes("lines a second"), "the flood was not cut");

  cli(sb, "new", "broken", `${sb.dir}/drafts`);
  const glance = `${sb.dir}/drafts/broken/Glance.qml`;
  writeFileSync(glance, `${readFileSync(glance, "utf8")}}\n`);
  cli(sb, "install", `${sb.dir}/drafts/broken`);
  cli(sb, "enable", "broken");
  await states(sb, (s) => s.broken?.includes("Glance.qml"), "the QML error was not reported");

  sb.ipc("isladevpanel", "tile", SCREEN, "weather");
  sb.ipc("isladevpanel", "close", SCREEN);
  expect(sb.deck(SCREEN).screen === SCREEN, "the shell stopped answering");
}

export const pluginFlow = {
  name: "flow-plugins",
  async run(sb) {
    try {
      await use(sb);
      await breakIt(sb);
      expect(await until(() => processes(sb, "hello").length === 0, 8000, 200), "the flooding helper is still running");
      cli(sb, "set", "hello", "misbehave", "no");
      cli(sb, "disable", "hello");
      cli(sb, "enable", "hello");
      expect(await until(() => processes(sb, "hello").length > 0, 8000, 200), "the helper did not start again");
      await states(sb, (s) => s.hello === "", "the plugin did not come back");
      sb.ipc("isladevpanel", "tile", SCREEN, "hello/greeting");
      expect(
        await until(() => sb.deck(SCREEN).openKey === "hello/greeting", 4000, 150),
        "its glance did not open again",
      );
      for (const id of ["hello", "broken"]) cli(sb, "disable", id);
      expect(
        await until(() => processes(sb, "hello").length === 0, 8000, 200),
        "the helper outlived its disabled plugin",
      );
      expect(await until(() => sb.deck(SCREEN).openKey === "", 4000, 150), "a disabled plugin left its card open");
      await states(sb, (s) => Object.keys(s).length === 0, "disabled plugins stayed loaded");
      for (const id of ["hello", "broken"]) cli(sb, "remove", id);
      expect(cli(sb, "list", "--json").trim() === "[]", "removed plugins are still listed");
    } finally {
      // A failed run leaves nothing behind for the next flows.
      for (const id of ["hello", "broken"])
        run(process.env.ISLA_PLUGIN_BIN || "isla-plugin", ["remove", id], {
          env: { ...process.env, XDG_CONFIG_HOME: `${sb.dir}/config`, XDG_STATE_HOME: `${sb.dir}/state` },
        });
    }
  },
};
