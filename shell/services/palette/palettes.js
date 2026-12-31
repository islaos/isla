// The palettes Isla ships (Laguna, ADW) and the conversions from every source's shape to colors.json's roles.
.pragma library

.import "../theme/color.js" as Color
.import "palette-builtins.js" as Builtins
.import "palette-color.js" as Pc

// A palette here is one mode's roles, the keys of colors.json (mode,
// primary, on_primary, secondary, tertiary, surface, surface_container,
// surface_container_high, on_surface, on_surface_variant, outline, error),
// plus `terminal`: {background, foreground, cursor, cursorText,
// selectionBg, selectionFg, normal: [8], bright: [8]} for the terminal
// templates. Sources give it as the m-prefixed keys (`mPrimary`, ... and
// `terminal`, the built-ins' shape), matugen's JSON or colors.json's own
// keys (palette.json).

const builtins = Builtins.builtins;

// One mode of a palette in the m-prefixed keys. Isla's ladder needs a
// third surface; it sits 2% from the surface toward the text, and the
// outline 26% toward it, as the desk's rendering of ADW did.
function fromMKeys(p, mode) {
    const surface = p.mSurface;
    const ink =
        p.mOnSurface || (mode === "light" ? Pc.mix(surface, "#000000", 0.85) : Pc.mix(surface, "#ffffff", 0.92));
    const roles = {
        mode: mode,
        primary: p.mPrimary,
        on_primary: p.mOnPrimary || Pc.inkOn(p.mPrimary),
        secondary: p.mSecondary,
        tertiary: p.mTertiary,
        surface: surface,
        surface_container: p.mSurfaceVariant || Pc.mix(surface, ink, 0.04),
        surface_container_high: Pc.mix(surface, ink, 0.02),
        on_surface: ink,
        on_surface_variant: p.mOnSurfaceVariant || Pc.mix(surface, ink, 0.7),
        outline: Pc.mix(p.mOutline || Pc.mix(surface, ink, 0.2), ink, 0.26),
        error: p.mError,
    };
    const t = p.terminal;
    roles.terminal = Pc.terminal(
        roles,
        mode,
        t
            ? Object.assign({}, t, {
                  normal: Pc.ansiList(t.normal),
                  bright: Pc.ansiList(t.bright),
              })
            : null
    );
    return Pc.normalised(roles);
}

// One mode of `matugen image --json hex` output: colors.json's keys are
// matugen's roles; the terminal comes from its base16 scheme.
function fromMatugen(json, mode) {
    const c = json.colors || {};
    const role = (name) => (c[name] && c[name][mode] ? c[name][mode].color : undefined);
    const roles = {
        mode: mode,
    };
    for (const name of [
        "primary",
        "on_primary",
        "secondary",
        "tertiary",
        "surface",
        "surface_container",
        "surface_container_high",
        "on_surface",
        "on_surface_variant",
        "outline",
        "error",
    ])
        roles[name] = role(name);
    const b = json.base16 || {};
    const base = (n) => (b["base0" + n] && b["base0" + n][mode] ? b["base0" + n][mode].color : undefined);
    const normal = ["0", "8", "B", "A", "D", "E", "C", "5"].map(base);
    const bright = ["3", "8", "B", "A", "D", "E", "C", "7"].map(base);
    roles.terminal = Pc.terminal(roles, mode, {
        background: base("0"),
        foreground: base("5"),
        normal: normal,
        bright: bright,
    });
    return Pc.normalised(roles);
}

// One mode of palette.json: either the m-prefixed keys per mode
// ({dark: {mPrimary, ...}, light: {...}}) or colors.json's keys per mode
// ({dark: {primary, surface, ...}}). The other mode stands in when one is
// missing.
function fromCustom(json, mode) {
    const p = json[mode] || json[mode === "light" ? "dark" : "light"];
    if (!p || typeof p !== "object") return null;
    if (p.mPrimary) return fromMKeys(p, mode);
    const roles = fromMKeys(
        {
            mPrimary: p.primary,
            mOnPrimary: p.on_primary,
            mSecondary: p.secondary,
            mTertiary: p.tertiary,
            mError: p.error,
            mSurface: p.surface,
            mSurfaceVariant: p.surface_container,
            mOnSurface: p.on_surface,
            mOnSurfaceVariant: p.on_surface_variant,
        },
        mode
    );
    for (const k of ["surface_container_high", "outline"]) if (Pc.valid(p[k])) roles[k] = p[k];
    roles.terminal = Pc.terminal(roles, mode, p.terminal);
    return Pc.normalised(roles);
}

// The roles a palette needs; missing or invalid ones make it unusable.
const required = [
    "primary",
    "on_primary",
    "secondary",
    "tertiary",
    "surface",
    "surface_container",
    "surface_container_high",
    "on_surface",
    "on_surface_variant",
    "outline",
    "error",
];

// The roles that fail, [] when the palette is whole.
function problems(roles) {
    if (!roles) return ["no palette"]; // i18n: not text
    return required.filter((k) => !Pc.valid(roles[k]));
}

// A palette's five swatches: accent, secondary, a container, the surface,
// the tertiary.
function swatches(roles) {
    if (!roles) return [];
    return [roles.primary, roles.secondary, roles.surface_container, roles.surface, roles.tertiary];
}

function builtin(id) {
    return Builtins.builtins.find((b) => b.id === id) || Builtins.builtins[0];
}
