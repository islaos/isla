// Color basics for the theme tokens: the {r, g, b, a} objects, parsing, formatting, mixing and WCAG contrast.
.pragma library

// Colors here are plain objects {r, g, b, a}, channels 0 to 1, so the same
// code runs in QML (Theme) and in Node (tools/themes/contrast.mjs).

function rgba(r, g, b, a) {
    return {
        r: r,
        g: g,
        b: b,
        a: a === undefined ? 1 : a
    };
}

// "#rgb", "#rrggbb", "#rrggbbaa" (CSS order) or "rgba(r, g, b, a)"
// (channels 0 to 255, alpha 0 to 1); null when it is none of them.
function parse(text) {
    if (typeof text !== "string")
        return null;
    const s = text.trim().toLowerCase();
    let m = /^#([0-9a-f]{3})$/.exec(s);
    if (m)
        return rgba(...m[1].split("").map(h => parseInt(h + h, 16) / 255), 1);
    m = /^#([0-9a-f]{6})([0-9a-f]{2})?$/.exec(s);
    if (m) {
        const v = [0, 2, 4].map(i => parseInt(m[1].substr(i, 2), 16) / 255);
        return rgba(v[0], v[1], v[2], m[2] ? parseInt(m[2], 16) / 255 : 1);
    }
    m = /^rgba?\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*(?:,\s*([\d.]+)\s*)?\)$/.exec(s);
    if (m) {
        const ch = [m[1], m[2], m[3]].map(Number);
        const a = m[4] === undefined ? 1 : Number(m[4]);
        if (ch.some(v => v > 255) || a > 1)
            return null;
        return rgba(ch[0] / 255, ch[1] / 255, ch[2] / 255, a);
    }
    return null;
}

function byte(v) {
    return Math.max(0, Math.min(255, Math.round(v * 255)));
}

function hex2(v) {
    return byte(v).toString(16).padStart(2, "0");
}

// "#rrggbb" (opaque) or "#aarrggbb", the form Qt reads.
function qt(c) {
    const rgb = hex2(c.r) + hex2(c.g) + hex2(c.b);
    return c.a >= 0.999 ? "#" + rgb : "#" + hex2(c.a) + rgb;
}

// "#rrggbb" or "rgba(r, g, b, a)", the form CSS reads.
function css(c) {
    if (c.a >= 0.999)
        return "#" + hex2(c.r) + hex2(c.g) + hex2(c.b);
    return `rgba(${byte(c.r)}, ${byte(c.g)}, ${byte(c.b)}, ${Math.round(c.a * 1000) / 1000})`;
}

// "r, g, b" for CSS's rgba(var(--x-rgb), alpha).
function triplet(c) {
    return [c.r, c.g, c.b].map(byte).join(", ");
}

function alpha(c, a) {
    return rgba(c.r, c.g, c.b, a);
}

// `a` moved toward `b` by `t` (0 is a, 1 is b), opaque.
function mix(a, b, t) {
    return rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
}

// A translucent `c` composited over an opaque `bg`.
function over(c, bg) {
    return mix(bg, c, c.a);
}

function luminance(c) {
    const lin = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

// WCAG contrast ratio, 1 to 21; a translucent `a` is taken over `b`.
function contrast(a, b) {
    const la = luminance(a.a < 0.999 ? over(a, b) : a);
    const lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

// The lowest contrast of `c` over any of `bgs`.
function worst(c, bgs) {
    return Math.min(...bgs.map(bg => contrast(c, bg)));
}
