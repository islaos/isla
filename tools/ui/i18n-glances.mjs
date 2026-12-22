// The pt-BR goldens of the glance cards whose content holds still: the weather and System cards, both on invented numbers.
import { systemCard } from "./states.mjs";

const shoot = (name, setup, teardown) => ({ name: `pt-br-card-${name}`, settle: 2500, teardown,
  async setup({ sb }) {
    sb.ipc("isladevstate", "setPref", "language", "pt_BR");
    await setup(sb);
  } });

export const GLANCE_STATES = [
  shoot("weather", (sb) => {
    sb.ipc("isladevweather", "fake");
    sb.ipc("isladevpanel", "tile", "DP-2", "weather");
  }),
  shoot("system", (sb) => systemCard({ sb }), ({ sb }) => sb.ipc("isladevsystem", "clear")),
];
