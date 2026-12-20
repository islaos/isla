// Monitor scales: the n/120 steps Hyprland accepts for a mode (whole logical pixels) and the 100, 125 and 150% choices.
.pragma library

// Hyprland takes a scale only when the mode divides into whole logical
// pixels; it tries n/120 steps (up first, then down) and uses the first
// that does (Monitor.cpp, "Invalid scale passed to monitor").
function fits(w, h, s) {
    const lw = w / s, lh = h / s;
    return Math.abs(lw - Math.round(lw)) < 1e-4 && Math.abs(lh - Math.round(lh)) < 1e-4;
}

function cleanScale(w, h, wanted) {
    if (fits(w, h, wanted))
        return wanted;
    const base = Math.round(wanted * 120);
    for (let i = 1; i < 90; i++) {
        if (fits(w, h, (base + i) / 120))
            return (base + i) / 120;
        if (base - i > 0 && fits(w, h, (base - i) / 120))
            return (base - i) / 120;
    }
    return 1;
}

// [[scale, "125%"], ...]: the nearest scales the mode takes to 100, 125
// and 150%, each once, and the one in use when it is none of them.
function scales(m) {
    const out = [];
    for (const want of [1, 1.25, 1.5]) {
        const s = cleanScale(m.width, m.height, want);
        if (!out.some(o => Math.abs(o[0] - s) < 1e-4))
            out.push([s, Math.round(s * 100) + "%"]);
    }
    if (!out.some(o => Math.abs(o[0] - m.scale) < 1e-3))
        out.push([m.scale, Math.round(m.scale * 100) + "%"]);
    return out.sort((a, b) => a[0] - b[0]);
}
