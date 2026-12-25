// The Settings app's pt-BR goldens, one a page; the Plugins one with the example plugin installed.
// About has none: it shows this machine's versions.
import { mkdirSync, writeFileSync } from "node:fs";
import { sleep } from "./lib/run.mjs";
import { cli } from "./flows/plugins.mjs";

const HELLO = new URL("../../examples/plugins/hello", import.meta.url).pathname;
const PAGES = ["lockidle", "keyboard", "privacy"];

// A made up place for Location: the network's would put this machine's city in a golden.
function place(sb, config) {
  mkdirSync(`${sb.dir}/config/isla`, { recursive: true });
  writeFileSync(`${sb.dir}/config/isla/weather.json`, `${JSON.stringify(config)}\n`);
}

const shoot = (page, extra = {}) => ({
  name: `pt-br-settings-${page}`,
  settle: 3000,
  async setup({ sb }) {
    sb.ipc("isladevstate", "setPref", "language", "pt_BR");
    await extra.before?.(sb);
    sb.ipc("isla-settings", "open", page);
  },
  teardown: extra.after,
});

// Features stays last: a page opened after it starts scrolled.
export const SETTINGS_STATES = [
  shoot("location", {
    before: (sb) => place(sb, { latitude: -15.79, longitude: -47.88, name: "Brasília" }),
    after: ({ sb }) => place(sb, {}),
  }),
  ...PAGES.map((page) => shoot(page)),
  shoot("plugins", {
    async before(sb) {
      cli(sb, "install", HELLO);
      await sleep(800);
      cli(sb, "enable", "hello");
      await sleep(800);
    },
    after({ sb }) {
      cli(sb, "disable", "hello");
      cli(sb, "remove", "hello");
    },
  }),
  shoot("mail"),
  shoot("features"),
];
