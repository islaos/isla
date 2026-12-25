// Contrast report of Isla's themes: every text role on every surface and the ladder steps, from the shell's own derivation.
//
// node tools/themes/contrast.mjs [--json] [--palette colors.json] [theme.json ...]
//
// The palette defaults to ~/.config/isla/colors.json (the brand defaults
// without it); theme files given are reported too. "Dark before" is the
// black theme as it was before the theme system (Theme.qml's ink at 60
// and 34%, Slack's surfaces), for comparison.
import { existsSync, readFileSync } from "node:fs";
import { basename } from "node:path";
import { load } from "./load.mjs";

const C = load("color.js");
const B = load("builtins.js");
const R = load("resolve.js");

const args = process.argv.slice(2);
const json = args.includes("--json");
const at = args.indexOf("--palette");
const colorsPath = at >= 0 ? args[at + 1] : `${process.env.HOME}/.config/isla/colors.json`;
const files = args.filter((a, i) => a !== "--json" && (at < 0 || (i !== at && i !== at + 1)));
const palette = Object.assign(
  {
    mode: "dark",
    primary: "#49a2fe",
    on_primary: "#031020",
    secondary: "#92ccff",
    tertiary: "#fb9769",
    surface: "#1e1e1e",
    surface_container: "#242424",
    surface_container_high: "#2c2c2c",
    on_surface: "#ffffff",
    on_surface_variant: "#b3b3b3",
    outline: "#3c3c3c",
    error: "#f45058",
  },
  existsSync(colorsPath) ? JSON.parse(readFileSync(colorsPath, "utf8")) : {},
);

const surfaces = ["rest", "sheet", "raised", "raisedHigh", "overlay", "hover", "selected", "input"];
const roles = ["ink", "inkDim", "inkFaint", "inkDisabled", "accent", "danger", "success"];
const steps = [
  ["sheet", "raised"],
  ["raised", "overlay"],
  ["raised", "raisedHigh"],
  ["sheet", "hover"],
  ["hover", "selected"],
  ["sheet", "selected"],
];

// The black theme before this change, from the old Theme.qml and Slack tokens.css.
function before() {
  const ink = C.parse(palette.mode === "light" ? palette.surface : palette.on_surface);
  const black = C.parse("#000000");
  const over = (a) => C.over(C.alpha(ink, a), black);
  return {
    name: "Dark before",
    variant: "dark",
    tokens: {
      rest: black,
      sheet: black,
      raised: C.parse("#121316"),
      raisedHigh: C.parse("#1e1f25"),
      overlay: C.parse("#16171b"),
      hover: over(0.09),
      selected: C.over(C.alpha(C.parse(palette.primary), 0.2), black),
      input: C.parse("#121316"),
      ink: ink,
      inkDim: C.alpha(ink, 0.6),
      inkFaint: C.alpha(ink, 0.34),
      inkDisabled: C.alpha(ink, 0.34),
      accent: C.parse(palette.primary),
      danger: C.parse(palette.error),
      success: C.parse("#2ec27e"),
      border: C.alpha(ink, 0.08),
    },
  };
}

function report(name, variant, t) {
  const table = {};
  for (const role of roles) table[role] = Object.fromEntries(surfaces.map((s) => [s, C.contrast(t[role], t[s])]));
  const ladder = steps.map(([a, b]) => ({ step: `${a} > ${b}`, ratio: C.contrast(t[b], t[a]) }));
  const hex = Object.fromEntries(Object.entries(t).map(([k, v]) => [k, C.css(v)]));
  return { name, variant, table, ladder, border: C.contrast(t.border, t.sheet), tokens: hex };
}

const entries = B.all(palette);
for (const f of files) {
  const errors = [];
  const entry = R.parseFile(basename(f), readFileSync(f, "utf8"), errors);
  errors.forEach((e) => console.error(e));
  if (entry) entries.push(entry);
}

const out = [report("Dark before", "dark", before().tokens)];
for (const entry of entries) {
  const errors = [];
  const r = R.resolve(entries, entry, palette, errors);
  errors.forEach((e) => console.error(e));
  out.push(report(entry.name, r.variant, r.tokens));
}

if (json) {
  console.log(JSON.stringify({ palette: colorsPath, themes: out }, null, 2));
} else {
  const fmt = (v, min) => (v < min ? `**${v.toFixed(2)}**` : v.toFixed(2));
  console.log(`Palette: ${colorsPath} (${palette.mode})\n`);
  for (const r of out) {
    console.log(`## ${r.name} (${r.variant})\n`);
    console.log(`| role | ${surfaces.join(" | ")} |\n|---|${surfaces.map(() => "---").join("|")}|`);
    for (const role of roles)
      console.log(
        `| ${role} | ${surfaces.map((s) => fmt(r.table[role][s], role === "inkDisabled" ? 3 : 4.5)).join(" | ")} |`,
      );
    console.log(
      `\nLadder: ${r.ladder.map((l) => `${l.step} ${l.ratio.toFixed(2)}`).join(", ")}; border on sheet ${r.border.toFixed(2)}\n`,
    );
  }
}
