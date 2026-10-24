// Hyprland monitor rules for the Settings app's Displays: the scales a mode takes (whole logical pixels), a monitor's full rule line, the neighbours a new size moves, the refresh rates of its mode, and hyprctl's batch replies.
.pragma library

// A monitor as `hyprctl -j monitors` reports it: { name, width, height,
// refreshRate, x, y, scale, transform, vrr, currentFormat, mirrorOf,
// colorManagementPreset, sdrBrightness, sdrSaturation, availableModes }.

function rate(r) {
    return Math.round(r * 100) / 100;
}

function scaleText(s) {
    return String(Math.round(s * 1e6) / 1e6);
}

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

// The monitor's whole rule: Hyprland's `keyword monitor` replaces every
// field, so mirroring, VRR, 10 bit colour and colour management are kept.
// `mirrorOf` is the mirrored monitor's id; the rule wants its name, from
// `all` (the same `hyprctl -j monitors` answer).
function line(m, all) {
    const parts = [m.name, m.width + "x" + m.height + "@" + rate(m.refreshRate), m.x + "x" + m.y, scaleText(m.scale)];
    if (m.transform)
        parts.push("transform", String(m.transform));
    const mirrored = mirrorName(m, all);
    if (mirrored !== "")
        parts.push("mirror", mirrored);
    if (/2101010/.test(m.currentFormat ?? ""))
        parts.push("bitdepth", "10");
    if (m.vrr)
        parts.push("vrr", "1");
    if (m.colorManagementPreset && m.colorManagementPreset !== "srgb") {
        parts.push("cm", m.colorManagementPreset);
        if (/hdr/.test(m.colorManagementPreset)) {
            if (typeof m.sdrBrightness === "number")
                parts.push("sdrbrightness", String(m.sdrBrightness));
            if (typeof m.sdrSaturation === "number")
                parts.push("sdrsaturation", String(m.sdrSaturation));
        }
    }
    return parts.join(",");
}

function mirrorName(m, all) {
    const id = m.mirrorOf;
    if (id === undefined || id === null || id === "none" || id === "")
        return "";
    const target = (all ?? []).find(o => String(o.id) === String(id));
    return target ? target.name : "";
}

// Its size in the layout: the mode over the scale, turned when rotated.
function logical(m) {
    const turned = m.transform % 2 === 1;
    return {
        w: Math.round((turned ? m.height : m.width) / m.scale),
        h: Math.round((turned ? m.width : m.height) / m.scale)
    };
}

// The other monitors that touched `old`'s right or bottom edge, moved by
// the change from `old`'s size to `now`'s (both as Hyprland reported
// them), so the layout keeps no gap or overlap.
function neighbours(monitors, old, now) {
    const before = logical(old), after = logical(now);
    const dx = after.w - before.w, dy = after.h - before.h;
    const out = [];
    for (const m of monitors) {
        if (m.name === old.name)
            continue;
        const moved = Object.assign({}, m);
        if (dx !== 0 && m.x >= old.x + before.w)
            moved.x = m.x + dx;
        if (dy !== 0 && m.y >= old.y + before.h)
            moved.y = m.y + dy;
        if (moved.x !== m.x || moved.y !== m.y)
            out.push(moved);
    }
    return out;
}

// The refresh rates its current resolution offers, highest first, whole
// hertz apart, at most `max` (the current one always among them).
function rates(m, max) {
    const size = m.width + "x" + m.height + "@";
    const found = [];
    for (const mode of m.availableModes ?? []) {
        if (!mode.startsWith(size))
            continue;
        const r = parseFloat(mode.slice(size.length));
        if (!isNaN(r) && !found.some(f => Math.round(f) === Math.round(r)))
            found.push(r);
    }
    found.sort((a, b) => b - a);
    const current = found.find(f => Math.round(f) === Math.round(m.refreshRate)) ?? m.refreshRate;
    const kept = found.slice(0, max);
    if (kept.length > 0 && !kept.includes(current)) {
        kept[kept.length - 1] = current;
        kept.sort((a, b) => b - a);
    }
    return kept.length > 0 ? kept : [m.refreshRate];
}

// hyprctl --batch exits 0 whatever happened, its replies run together
// ("okok"): every one has to be "ok".
function allOk(out) {
    return out.trim() !== "" && out.replace(/ok/g, "").trim() === "";
}

// What the monitor reported differs from what was asked: its words, or "".
function mismatch(asked, got) {
    if (!got)
        return "Hyprland lost the monitor " + asked.name + ".";
    if (Math.abs(got.scale - asked.scale) > 1e-3)
        return "Hyprland used " + Math.round(got.scale * 100) + "% on " + asked.name + " instead.";
    if (Math.round(got.refreshRate) !== Math.round(asked.refreshRate))
        return "Hyprland kept " + Math.round(got.refreshRate) + " Hz on " + asked.name + ".";
    return "";
}
