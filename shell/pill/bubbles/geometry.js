// Bubble and ear geometry: the goo neck path, the gap between rects, the pull bud pose and the frame trace rows.
.pragma library

function clamp(v, a, b) {
    return Math.max(a, Math.min(b, v));
}

function lerp(a, b, t) {
    return a + (b - a) * t;
}

// An hourglass from rect A to rect B ({ l, r, t, b }) whose waist is
// thinner than its ends, `t` px wide at the ends' scale (an ear's 18 at
// full tether and 100% notification size). Under the goo threshold its
// ends become concave fillets, and once the waist drops under about 5 px
// it breaks in the middle. Returns an SVG path, "" when there is no neck.
// `dx`, `dy` offset every point (the goo layer's origin).
function path(A, B, t, ox, oy) {
    const inset = 8;
    const bcx = (B.l + B.r) / 2, bcy = (B.t + B.b) / 2;
    const ax = clamp(bcx, A.l + inset, A.r - inset), ay = clamp(bcy, A.t + inset, A.b - inset);
    const bx = clamp(ax, B.l + inset, B.r - inset), by = clamp(ay, B.t + inset, B.b - inset);
    const dx = bx - ax, dy = by - ay, len = Math.hypot(dx, dy);
    if (len < 1 || t < 1)
        return "";
    const nx = -dy / len, ny = dx / len;
    const E = t * 1.5, W = t * 0.62;
    const co = (4 * W - E) / 6;
    const p = (x, y, k) => (x + nx * k + ox).toFixed(2) + " " + (y + ny * k + oy).toFixed(2);
    const m1x = lerp(ax, bx, 1 / 3), m1y = lerp(ay, by, 1 / 3);
    const m2x = lerp(ax, bx, 2 / 3), m2y = lerp(ay, by, 2 / 3);
    return "M" + p(ax, ay, E / 2) + " C" + p(m1x, m1y, co) + " " + p(m2x, m2y, co) + " " + p(bx, by, E / 2) + " L" + p(bx, by, -E / 2) + " C" + p(m2x, m2y, -co) + " " + p(m1x, m1y, -co) + " " + p(ax, ay, -E / 2) + " Z";
}

// Gap between two rects (0 when they touch or overlap).
function gap(A, B) {
    const gx = Math.max(A.l - B.r, B.l - A.r, 0);
    const gy = Math.max(A.t - B.b, B.t - A.b, 0);
    return Math.hypot(gx, gy);
}

// The bud's pose for a pull of (dx, dy) under a pill whose bottom is
// `bottom` and centre `cx`, for a bubble `w` wide: gap -32 + 1.2 dy until
// 36 px, then a soft tail.
function bud(dx, dy, cx, bottom, w, pinAt) {
    const g = dy <= pinAt ? -32 + dy * 1.2 : 11.2 + 34 * (1 - Math.exp(-(dy - pinAt) / 40));
    const k = clamp(dy / pinAt, 0, 1);
    return {
        x: cx + clamp(dx * 0.35, -40, 40) - w / 2,
        y: bottom + g,
        s: 0.7 + 0.3 * k,
        ink: clamp((g + 14) / 20, 0, 1),
        tether: clamp(1 - Math.max(0, g) / 32, 0, 1)
    };
}

function round1(v) {
    return Math.round(v * 10) / 10;
}

function round2(v) {
    return Math.round(v * 100) / 100;
}

// Frame trace rows (tools/gestures) for Bubble and Ear items, `ox` added
// to every x (window to monitor coordinates).
function trace(bubbles, ears, ox) {
    const bs = bubbles.map(b => ({
                kind: "bubble",
                key: b.key,
                side: b.side,
                mode: b.mode,
                x: round1(b.rect.x + ox),
                y: round1(b.rect.y),
                w: round1(b.rect.w),
                h: round1(b.rect.h),
                r: round1(b.br.value * b.sc),
                s: round2(b.ss.value),
                vis: round2(b.vis.value),
                tether: round2(b.tether.value),
                ink: round2(b.ink.value)
            }));
    const es = ears.map(e => ({
                kind: "ear",
                key: e.key,
                side: e.side,
                phase: e.phase,
                x: round1(e.vl + ox),
                y: 0,
                w: round1(e.vw),
                h: round1(e.bodyHeight * e.s.value),
                r: round1(e.bodyRadius * e.s.value),
                o: round1(e.o.value),
                s: round2(e.s.value),
                tether: round2(e.tether.value),
                ink: round2(e.ink.value)
            }));
    return bs.concat(es);
}
