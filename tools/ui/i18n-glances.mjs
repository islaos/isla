// The pt-BR goldens of the glance cards whose content holds still (the weather and System cards on invented numbers, a paused timer), and a language change with a card open.
import { join } from "node:path";
import { language, looks, golden } from "./i18n-look.mjs";
import { sleep } from "./lib/run.mjs";
import { systemCard, WINDOW } from "./states.mjs";

// A paused timer's card reads the same at any hour.
const pausedTimer = (sb) => {
  sb.ipc("isladevtimer", "start", "300", "");
  sb.ipc("isladevtimer", "pause");
  sb.ipc("isladevpanel", "tile", "DP-2", "timer");
};

const shoot = (name, setup, teardown) => ({
  name: `pt-br-card-${name}`,
  settle: 2500,
  teardown,
  async setup({ sb }) {
    language(sb, "pt_BR");
    await setup(sb);
  },
});

export const GLANCE_STATES = [
  shoot("weather", (sb) => {
    sb.ipc("isladevweather", "fake");
    sb.ipc("isladevpanel", "tile", "DP-2", "weather");
  }),
  shoot(
    "system",
    (sb) => systemCard({ sb }),
    ({ sb }) => sb.ipc("isladevsystem", "clear"),
  ),
  shoot("timer", pausedTimer, ({ sb }) => sb.ipc("isladevtimer", "idle")),
];

export const GLANCE_FLOWS = [
  {
    name: "flow-language-switch-glance",
    async run(sb) {
      const english = join(sb.dir, "i18n-glance-english.png");
      pausedTimer(sb);
      await sleep(2500);
      sb.shot(english, WINDOW);
      language(sb, "pt_BR");
      await looks(sb, english, 0.1, "choosing pt_BR changed no text on the open timer card", true);
      await golden(sb, "pt-br-card-timer", "the open timer card does not read as its pt-BR golden");
      language(sb, "system");
      await looks(sb, english, 0.1, "going back to System did not bring the English card back");
      sb.ipc("isladevtimer", "idle");
    },
  },
];
