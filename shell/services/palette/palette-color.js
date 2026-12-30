// The color helpers every palette source shares: mixing, ink, validation, "#rrggbb" normalising and the terminal colors.
.pragma library

.import "../theme/color.js" as Color
.import "palette-builtins.js" as Builtins

function hex(c) {
    return Color.css(Color.rgba(c.r, c.g, c.b, 1));
}

// `a` moved toward `b` by `t`, as "#rrggbb".
function mix(a, b, t) {
    const x = Color.parse(a),
        y = Color.parse(b);
    return x && y ? hex(Color.mix(x, y, t)) : a;
}

// Black or white, whichever reads better on `bg`.
function inkOn(bg) {
    const c = Color.parse(bg);
    if (!c) return "#ffffff";
    return Color.contrast(c, Color.rgba(1, 1, 1, 1)) >= Color.contrast(c, Color.rgba(0, 0, 0, 1))
        ? "#ffffff"
        : "#000000";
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
        mode: roles.mode,
    };
    for (const k of Object.keys(roles)) if (k !== "mode" && k !== "terminal") out[k] = six(roles[k]);
    const t = roles.terminal;
    if (t) {
        out.terminal = {};
        for (const k of Object.keys(t)) out.terminal[k] = Array.isArray(t[k]) ? t[k].map(six) : six(t[k]);
    }
    return out;
}

// The terminal colors: `given` where it has them, else the roles and
// GNOME's ANSI set of the mode.
function terminal(roles, mode, given) {
    const g = given || {};
    const set = Builtins.ansi[mode === "light" ? "light" : "dark"];
    const list = (l, d) => (Array.isArray(l) && l.length === 8 && l.every(valid) ? l : d);
    const pick = (v, d) => (valid(v) ? v : d);
    return {
        background: pick(g.background, roles.surface),
        foreground: pick(g.foreground, roles.on_surface),
        cursor: pick(g.cursor, roles.primary),
        cursorText: pick(g.cursorText, roles.on_primary),
        selectionBg: pick(g.selectionBg, roles.primary),
        selectionFg: pick(g.selectionFg, roles.on_primary),
        normal: list(g.normal, set.normal),
        bright: list(g.bright, set.bright),
    };
}

// ANSI objects ({black, red, ...}) as lists.
function ansiList(o) {
    if (!o || typeof o !== "object") return null;
    return ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"].map((k) => o[k]); // i18n: not text
}
