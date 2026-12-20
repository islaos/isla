// Lightness moves until a ratio holds: HSL conversion, the legible shade of a color, surface steps and quieter text levels.
.pragma library

.import "color-math.js" as M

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
        return M.rgba(l, l, l, 1);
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
    return M.rgba(ch(h + 1 / 3), ch(h), ch(h - 1 / 3), 1);
}

// `c` with its HSL lightness moved toward white (`up`) or black until it
// holds `ratio` over every one of `bgs`; hue and saturation kept. As close
// to `c` as the ratio allows; `c` itself when it already holds.
function legibleOn(c, bgs, ratio, up) {
    if (M.worst(c, bgs) >= ratio)
        return c;
    const [h, s, l] = toHsl(c);
    let lo = l;
    let hi = up ? 1 : 0;
    if (M.worst(fromHsl(h, s, hi), bgs) < ratio)
        return fromHsl(h, s, hi);
    for (let i = 0; i < 24; i++) {
        const mid = (lo + hi) / 2;
        if (M.worst(fromHsl(h, s, mid), bgs) >= ratio)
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
    if (M.contrast(M.mix(from, to, 1), from) < ratio)
        return M.mix(from, to, 1);
    for (let i = 0; i < 24; i++) {
        const mid = (lo + hi) / 2;
        if (M.contrast(M.mix(from, to, mid), from) >= ratio)
            hi = mid;
        else
            lo = mid;
    }
    return M.mix(from, to, hi);
}

// `ink` moved toward `bg` as far as it can while holding `ratio` over every
// one of `bgs`: a quieter text level of the same hue.
function quieter(ink, bg, bgs, ratio) {
    let lo = 0;
    let hi = 1;
    if (M.worst(ink, bgs) < ratio)
        return ink;
    for (let i = 0; i < 24; i++) {
        const mid = (lo + hi) / 2;
        if (M.worst(M.mix(ink, bg, mid), bgs) >= ratio)
            lo = mid;
        else
            hi = mid;
    }
    return M.mix(ink, bg, lo);
}

// Black or white, whichever reads better on `bg`; `preferred` when it
// already holds 4.5:1.
function inkOn(bg, preferred) {
    if (preferred && M.contrast(preferred, bg) >= 4.5)
        return preferred;
    const black = M.rgba(0, 0, 0, 1);
    const white = M.rgba(1, 1, 1, 1);
    return M.contrast(black, bg) >= M.contrast(white, bg) ? black : white;
}
