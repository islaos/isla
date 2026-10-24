// The palettes Isla ships (Laguna, ADW) and the conversions from every source's shape to colors.json's roles.
.pragma library

.import "../theme/color.js" as Color

// A palette here is one mode's roles, the keys of colors.json (mode,
// primary, on_primary, secondary, tertiary, surface, surface_container,
// surface_container_high, on_surface, on_surface_variant, outline, error),
// plus `terminal`: {background, foreground, cursor, cursorText,
// selectionBg, selectionFg, normal: [8], bright: [8]} for the terminal
// templates. Sources give it as Noctalia's community format (`mPrimary`,
// ... and `terminal`), Noctalia's catalog (six roles), matugen's JSON or
// colors.json's own keys (palette.json).

// GNOME's terminal colors (ADW), the ANSI set for palettes without one.
const ansi = {
    dark: {
        normal: ["#241f31", "#c01c28", "#2ec27e", "#f5c211", "#1e78e4", "#9841bb", "#0ab9dc", "#c0bfbc"],
        bright: ["#5e5c64", "#ed333b", "#57e389", "#f8e45c", "#51a1ff", "#c061cb", "#4fd2fd", "#ffffff"]
    },
    light: {
        normal: ["#171421", "#c01c28", "#26a269", "#a2734c", "#12488b", "#a347ba", "#2aa1b3", "#d0cfcc"],
        bright: ["#5e5c64", "#f66151", "#33d17a", "#e5a50a", "#3584e4", "#c061cb", "#33c7de", "#ffffff"]
    }
};

// Built-in palettes in Noctalia's community format, one entry per mode.
// Laguna is the brand's (the island's own defaults, ThemeColors); ADW is
// GNOME's Adwaita, ported from the community palette the desk ran.
const builtins = [
    {
        id: "laguna",
        name: "Laguna",
        dark: {
            mPrimary: "#49a2fe",
            mOnPrimary: "#031020",
            mSecondary: "#92ccff",
            mTertiary: "#fb9769",
            mError: "#f45058",
            mSurface: "#1e1e1e",
            mOnSurface: "#ffffff",
            mSurfaceVariant: "#242424",
            mOnSurfaceVariant: "#b3b3b3",
            mOutline: "#3c3c3c"
        },
        light: {
            mPrimary: "#1d6fd1",
            mOnPrimary: "#ffffff",
            mSecondary: "#3a6a99",
            mTertiary: "#b8541f",
            mError: "#c4313a",
            mSurface: "#f3eee6",
            mOnSurface: "#031020",
            mSurfaceVariant: "#ebe5db",
            mOnSurfaceVariant: "#3e4a57",
            mOutline: "#b9b2a8"
        }
    },
    {
        id: "adw",
        name: "ADW",
        dark: {
            mPrimary: "#3584e4",
            mOnPrimary: "#ffffff",
            mSecondary: "#1b467c",
            mTertiary: "#ffffff",
            mError: "#c01c28",
            mSurface: "#242424",
            mOnSurface: "#ffffff",
            mSurfaceVariant: "#1e1e1e",
            mOnSurfaceVariant: "#ffffff",
            mOutline: "#3d3846",
            terminal: {
                background: "#1e1e1e",
                foreground: "#ffffff",
                cursor: "#3584e4",
                cursorText: "#ffffff",
                selectionBg: "#3584e4",
                selectionFg: "#ffffff"
            }
        },
        light: {
            mPrimary: "#3584e4",
            mOnPrimary: "#ffffff",
            mSecondary: "#2e3436",
            mTertiary: "#2ec27e",
            mError: "#e01b24",
            mSurface: "#fafafa",
            mOnSurface: "#2e3436",
            mSurfaceVariant: "#ffffff",
            mOnSurfaceVariant: "#2e3436",
            mOutline: "#d6d6d6",
            terminal: {
                background: "#ffffff",
                foreground: "#2e3436",
                cursor: "#3584e4",
                cursorText: "#ffffff",
                selectionBg: "#3584e4",
                selectionFg: "#ffffff"
            }
        }
    }
];

function hex(c) {
    return Color.css(Color.rgba(c.r, c.g, c.b, 1));
}

// `a` moved toward `b` by `t`, as "#rrggbb".
function mix(a, b, t) {
    const x = Color.parse(a), y = Color.parse(b);
    return x && y ? hex(Color.mix(x, y, t)) : a;
}

// Black or white, whichever reads better on `bg`.
function inkOn(bg) {
    const c = Color.parse(bg);
    if (!c)
        return "#ffffff";
    return Color.contrast(c, Color.rgba(1, 1, 1, 1)) >= Color.contrast(c, Color.rgba(0, 0, 0, 1)) ? "#ffffff" : "#000000";
}

function valid(s) {
    return Color.parse(s) !== null;
}

// A color as opaque "#rrggbb", whatever form it came in (#rgb,
// #rrggbbaa, rgba()); undefined when it is no color, so problems() names it.
function six(s) {
    const c = Color.parse(s);
    return c ? hex(c) : undefined;
}

// Every role and terminal color as "#rrggbb", once, so the templates only
// ever see six hex digits.
function normalised(roles) {
    const out = {
        mode: roles.mode
    };
    for (const k of Object.keys(roles))
        if (k !== "mode" && k !== "terminal")
            out[k] = six(roles[k]);
    const t = roles.terminal;
    if (t) {
        out.terminal = {};
        for (const k of Object.keys(t))
            out.terminal[k] = Array.isArray(t[k]) ? t[k].map(six) : six(t[k]);
    }
    return out;
}

// The terminal colors: `given` where it has them, else the roles and
// GNOME's ANSI set of the mode.
function terminal(roles, mode, given) {
    const g = given || {};
    const set = ansi[mode === "light" ? "light" : "dark"];
    const list = (l, d) => Array.isArray(l) && l.length === 8 && l.every(valid) ? l : d;
    const pick = (v, d) => valid(v) ? v : d;
    return {
        background: pick(g.background, roles.surface),
        foreground: pick(g.foreground, roles.on_surface),
        cursor: pick(g.cursor, roles.primary),
        cursorText: pick(g.cursorText, roles.on_primary),
        selectionBg: pick(g.selectionBg, roles.primary),
        selectionFg: pick(g.selectionFg, roles.on_primary),
        normal: list(g.normal, set.normal),
        bright: list(g.bright, set.bright)
    };
}

// Noctalia's ANSI objects ({black, red, ...}) as lists.
function ansiList(o) {
    if (!o || typeof o !== "object")
        return null;
    return ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"].map(k => o[k]);
}

// One mode of a palette in Noctalia's community format. Isla's ladder
// needs a third surface; it sits 2% from the surface toward the text, and
// the outline 26% toward it, as Noctalia's own rendering of ADW does.
function fromNoctalia(p, mode) {
    const surface = p.mSurface;
    const ink = p.mOnSurface || (mode === "light" ? mix(surface, "#000000", 0.85) : mix(surface, "#ffffff", 0.92));
    const roles = {
        mode: mode,
        primary: p.mPrimary,
        on_primary: p.mOnPrimary || inkOn(p.mPrimary),
        secondary: p.mSecondary,
        tertiary: p.mTertiary,
        surface: surface,
        surface_container: p.mSurfaceVariant || mix(surface, ink, 0.04),
        surface_container_high: mix(surface, ink, 0.02),
        on_surface: ink,
        on_surface_variant: p.mOnSurfaceVariant || mix(surface, ink, 0.7),
        outline: mix(p.mOutline || mix(surface, ink, 0.2), ink, 0.26),
        error: p.mError
    };
    const t = p.terminal;
    roles.terminal = terminal(roles, mode, t ? Object.assign({}, t, {
        normal: ansiList(t.normal),
        bright: ansiList(t.bright)
    }) : null);
    return normalised(roles);
}

// One mode of a catalog entry (primary, secondary, tertiary, error,
// surface, surfaceVariant).
function fromCatalog(p, mode) {
    return fromNoctalia({
        mPrimary: p.primary,
        mSecondary: p.secondary,
        mTertiary: p.tertiary,
        mError: p.error,
        mSurface: p.surface,
        mSurfaceVariant: p.surfaceVariant
    }, mode);
}

// One mode of `matugen image --json hex` output: colors.json's keys are
// matugen's roles; the terminal comes from its base16 scheme.
function fromMatugen(json, mode) {
    const c = json.colors || {};
    const role = name => c[name] && c[name][mode] ? c[name][mode].color : undefined;
    const roles = {
        mode: mode
    };
    for (const name of ["primary", "on_primary", "secondary", "tertiary", "surface", "surface_container", "surface_container_high", "on_surface", "on_surface_variant", "outline", "error"])
        roles[name] = role(name);
    const b = json.base16 || {};
    const base = n => b["base0" + n] && b["base0" + n][mode] ? b["base0" + n][mode].color : undefined;
    const normal = ["0", "8", "B", "A", "D", "E", "C", "5"].map(base);
    const bright = ["3", "8", "B", "A", "D", "E", "C", "7"].map(base);
    roles.terminal = terminal(roles, mode, {
        background: base("0"),
        foreground: base("5"),
        normal: normal,
        bright: bright
    });
    return normalised(roles);
}

// One mode of palette.json: either Noctalia's format per mode
// ({dark: {mPrimary, ...}, light: {...}}) or colors.json's keys per mode
// ({dark: {primary, surface, ...}}). The other mode stands in when one is
// missing.
function fromCustom(json, mode) {
    const p = json[mode] || json[mode === "light" ? "dark" : "light"];
    if (!p || typeof p !== "object")
        return null;
    if (p.mPrimary)
        return fromNoctalia(p, mode);
    const roles = fromNoctalia({
        mPrimary: p.primary,
        mOnPrimary: p.on_primary,
        mSecondary: p.secondary,
        mTertiary: p.tertiary,
        mError: p.error,
        mSurface: p.surface,
        mSurfaceVariant: p.surface_container,
        mOnSurface: p.on_surface,
        mOnSurfaceVariant: p.on_surface_variant
    }, mode);
    for (const k of ["surface_container_high", "outline"])
        if (valid(p[k]))
            roles[k] = p[k];
    roles.terminal = terminal(roles, mode, p.terminal);
    return normalised(roles);
}

// The roles a palette needs; missing or invalid ones make it unusable.
const required = ["primary", "on_primary", "secondary", "tertiary", "surface", "surface_container", "surface_container_high", "on_surface", "on_surface_variant", "outline", "error"];

// The roles that fail, [] when the palette is whole.
function problems(roles) {
    if (!roles)
        return ["no palette"];
    return required.filter(k => !valid(roles[k]));
}

// A palette's five swatches: accent, secondary, a container, the surface,
// the tertiary.
function swatches(roles) {
    if (!roles)
        return [];
    return [roles.primary, roles.secondary, roles.surface_container, roles.surface, roles.tertiary];
}

function builtin(id) {
    return builtins.find(b => b.id === id) || builtins[0];
}
