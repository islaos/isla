// The Super shortcuts the flows press, bound in the sandbox compositor.
import { existsSync, writeFileSync } from "node:fs";

/** Binds the real config's Super shortcuts (modules/hyprland.lua) in the sandbox compositor, which has none. */
export function installBinds(sb, config) {
  const marker = `${sb.dir}/ui-check-binds`; // an attached sandbox keeps the binds of an earlier run
  if (existsSync(marker)) return;
  writeFileSync(marker, "");
  const qs = (fn) => `hl.dsp.exec_cmd('qs -p ${config} ipc call isla ${fn}')`;
  const bind = (keys, fn, extra = "") => sb.sb("hyprctl", "eval", `hl.bind('${keys}', ${qs(fn)}${extra})`);
  bind("SUPER + I", "toggleHome");
  bind("SUPER + C", "toggleControl");
  bind("SUPER + V", "toggleClipboard");
  bind("Super_L", "superTap", ", { release = true, ignore_mods = true }");
}
