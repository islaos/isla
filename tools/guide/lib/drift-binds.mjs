// The binds drift-check.mjs reads: every bind of modules/hyprland.lua as a normalized combo.

export const BIND_FILES = ["modules/hyprland.lua"];

const MOD_ORDER = ["SUPER", "CTRL", "ALT", "SHIFT"];

// "$mainMod SHIFT" and "D" as "SUPER SHIFT, D".
export function combo(mods, key) {
  const set = mods
    .replace(/\$mainMod/g, "SUPER")
    .toUpperCase()
    .split(/\s+/)
    .filter((m) => m !== "");
  set.sort((a, b) => MOD_ORDER.indexOf(a) - MOD_ORDER.indexOf(b));
  return set.join(" ") + ", " + key.trim();
}

// A line's combos: a `bind("name", { "KEYS", ... }` of modules/hyprland.lua's
// table, or a literal `hl.bind(...)`.
function lineKeys(line) {
  const row = line.match(/\bbind\(\s*"\w+",\s*\{([^}]*)\}/);
  if (row) return [...row[1].matchAll(/"([^"]+)"/g)].map((m) => m[1]);
  const m = line.match(/hl\.bind\(\s*(mainMod\s*\.\.\s*)?["']([^"']+)["']\s*,/);
  return m ? [(m[1] ? "SUPER" : "") + m[2]] : [];
}

function normal(raw) {
  const parts = raw
    .split("+")
    .map((s) => s.trim())
    .filter((s) => s !== "");
  const key = parts.pop() ?? "";
  const mods = parts.length === 0 && key === "Super_L" ? "SUPER" : parts.join(" ");
  return combo(mods, key);
}

// Every bind of BIND_FILES: { combo, where }.
export function binds(read) {
  return BIND_FILES.flatMap((file) =>
    read(file)
      .split("\n")
      .flatMap((line, i) =>
        (line.trim().startsWith("--") ? [] : lineKeys(line)).map((key) => ({
          combo: normal(key),
          where: file + ":" + (i + 1),
        })),
      ),
  );
}
