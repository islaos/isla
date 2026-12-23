// Gesture math of the pill (SPEC 4.1, 4.2): thresholds, axis lock, rubber band past the ends and the release projection.
.pragma library

// The numbers shared with the mock (Final.T, Final.Input.G).
const T = {
    slop: 6,
    axisBias: 1.1,
    dragDistance: 110,
    flick: 0.18,
    velocityCap: 12,
    wheelLock: 140,
    wheelSettle: 150,
    notch: 50,
    longPress: 450,
    detach: 36,
    pushClose: 30,
    flickUp: 30,
    flickFast: 12,
    flickMs: 260
};

// Past the first or last glance a drag still moves, ever more stiffly.
function rubber(over) {
    return Math.sign(over) * (1 - 1 / (1 + Math.abs(over) * 0.9)) * 0.32;
}

// A raw fractional position bent by the rubber band outside 0..n-1.
function banded(raw, n) {
    if (raw < 0)
        return rubber(raw);
    if (raw > n - 1)
        return n - 1 + rubber(raw - (n - 1));
    return raw;
}

// The axis a press that passed the slop locks to: "x" (pages), "down"
// (detach) or "up" (dismiss a temporary glance).
function axisOf(dx, dy) {
    if (Math.abs(dx) > Math.abs(dy) * T.axisBias)
        return "x";
    return dy > 0 ? "down" : "up"; // i18n: not text
}

// Pointer velocity in px/ms over the kept samples [[t, x], ...]; zero
// when the pointer has rested 80 ms or more before `now`.
function velocity(samples, now) {
    if (samples.length < 2)
        return 0;
    const a = samples[0];
    const b = samples[samples.length - 1];
    if (now - b[0] >= 80)
        return 0;
    return b[0] - a[0] > 0 ? (b[1] - a[1]) / (b[0] - a[0]) : 0;
}

// The release: projects the velocity 0.18 s ahead, rounds, at most one
// glance from where the drag started. Returns { index, velocity } with
// the velocity in glances per second, capped at 12.
function release(pos, start, vx) {
    const vPages = -vx * 1000 / T.dragDistance;
    const base = Math.round(start);
    const projected = Math.round(pos + vPages * T.flick);
    return {
        index: Math.max(base - 1, Math.min(base + 1, projected)),
        velocity: Math.max(-T.velocityCap, Math.min(T.velocityCap, vPages))
    };
}

// A flick up that dismisses a temporary glance: 30 px, or 12 px in
// under 260 ms.
function flicked(dy, ms) {
    return dy < -T.flickUp || (dy < -T.flickFast && ms < T.flickMs);
}
