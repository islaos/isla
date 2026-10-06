// Color math for the theme tokens: parsing, mixing, WCAG contrast and lightness moves until a ratio holds.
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

function toHsl(c) {
    const max = Math.max(c.r, c.g, c.b);
    const min = Math.min(c.r, c.g, c.b);
    const l = (max + min) / 2;
    if (max === min)
        return [0, 0, l];
    const d = max - min;
    const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    let h = max === c.r ? (c.g - c.b) / d + (c.g < c.b ? 6 : 0) : max === c.g ? (c.b - c.r) / d + 2 : (c.r - c.g) / d + 4;
    return [h / 6, s, l];
}

function fromHsl(h, s, l) {
    if (s === 0)
        return rgba(l, l, l, 1);
    const q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    const p = 2 * l - q;
    const ch = t => {
        const u = t < 0 ? t + 1 : t > 1 ? t - 1 : t;
        if (u < 1 / 6)
            return p + (q - p) * 6 * u;
        if (u < 1 / 2)
            return q;
        if (u < 2 / 3)
            return p + (q - p) * (2 / 3 - u) * 6;
        return p;
    };
    return rgba(ch(h + 1 / 3), ch(h), ch(h - 1 / 3), 1);
}

// `c` with its HSL lightness moved toward white (`up`) or black until it
// holds `ratio` over every one of `bgs`; hue and saturation kept. As close
// to `c` as the ratio allows; `c` itself when it already holds.
function legibleOn(c, bgs, ratio, up) {
    if (worst(c, bgs) >= ratio)
        return c;
    const [h, s, l] = toHsl(c);
    let lo = l;
    let hi = up ? 1 : 0;
    if (worst(fromHsl(h, s, hi), bgs) < ratio)
        return fromHsl(h, s, hi);
    for (let i = 0; i < 24; i++) {
        const mid = (lo + hi) / 2;
        if (worst(fromHsl(h, s, mid), bgs) >= ratio)
            hi = mid;
        else
            lo = mid;
    }
    return fromHsl(h, s, hi);
}

// `from` moved toward `to` just far enough to stand `ratio` apart from
// `from` (a surface step), or all the way when even `to` does not.
function step(from, to, ratio) {
    let lo = 0;
    let hi = 1;
    if (contrast(mix(from, to, 1), from) < ratio)
        return mix(from, to, 1);
    for (let i = 0; i < 24; i++) {
        const mid = (lo + hi) / 2;
        if (contrast(mix(from, to, mid), from) >= ratio)
            hi = mid;
        else
            lo = mid;
    }
    return mix(from, to, hi);
}

// `ink` moved toward `bg` as far as it can while holding `ratio` over every
// one of `bgs`: a quieter text level of the same hue.
function quieter(ink, bg, bgs, ratio) {
    let lo = 0;
    let hi = 1;
    if (worst(ink, bgs) < ratio)
        return ink;
    for (let i = 0; i < 24; i++) {
        const mid = (lo + hi) / 2;
        if (worst(mix(ink, bg, mid), bgs) >= ratio)
            lo = mid;
        else
            hi = mid;
    }
    return mix(ink, bg, lo);
}

// Black or white, whichever reads better on `bg`; `preferred` when it
// already holds 4.5:1.
function inkOn(bg, preferred) {
    if (preferred && contrast(preferred, bg) >= 4.5)
        return preferred;
    const black = rgba(0, 0, 0, 1);
    const white = rgba(1, 1, 1, 1);
    return contrast(black, bg) >= contrast(white, bg) ? black : white;
}
