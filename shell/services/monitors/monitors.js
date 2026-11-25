// Hyprland monitor rules for the Settings app's Displays: the scales a mode takes (whole logical pixels), a monitor's full rule line, the neighbours a new size moves, its resolutions and refresh rates, a lost EDID's safe mode, and hyprctl's batch replies.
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

// The monitor's whole rule: Hyprland's `hl.monitor` replaces every field,
// so mirroring, VRR, 10 bit colour and colour management are kept.
// `mirrorOf` is the mirrored monitor's id; the rule wants its name, from
// `all` (the same `hyprctl -j monitors` answer).
function line(m, all) {
    const fields = [
        "output = " + JSON.stringify(m.name),
        "mode = " + JSON.stringify(m.width + "x" + m.height + "@" + rate(m.refreshRate)),
        "position = " + JSON.stringify(m.x + "x" + m.y),
        "scale = " + scaleText(m.scale)
    ];
    if (m.transform)
        fields.push("transform = " + String(m.transform));
    const mirrored = mirrorName(m, all);
    if (mirrored !== "")
        fields.push("mirror = " + JSON.stringify(mirrored));
    if (/2101010/.test(m.currentFormat ?? ""))
        fields.push("bitdepth = 10");
    if (m.vrr)
        fields.push("vrr = 1");
    if (m.colorManagementPreset && m.colorManagementPreset !== "srgb") {
        fields.push("cm = " + JSON.stringify(m.colorManagementPreset));
        if (/hdr/.test(m.colorManagementPreset)) {
            if (typeof m.sdrBrightness === "number")
                fields.push("sdrbrightness = " + String(m.sdrBrightness));
            if (typeof m.sdrSaturation === "number")
                fields.push("sdrsaturation = " + String(m.sdrSaturation));
        }
    }
    return "hl.monitor({ " + fields.join(", ") + " })";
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

function rect(m) {
    return Object.assign({ x: m.x, y: m.y }, logical(m));
}

function crosses(a0, a1, b0, b1) {
    return a0 < b1 && b0 < a1;
}

function overlap(a, b) {
    return crosses(a.x, a.x + a.w, b.x, b.x + b.w) && crosses(a.y, a.y + a.h, b.y, b.y + b.h);
}

// The monitors pushed along one axis by `from`: those past its far edge
// within its band, then those past a pushed one's far edge within its.
function chain(others, from, across) {
    const past = (a, b) => across ? b.x >= a.x + a.w && crosses(a.y, a.y + a.h, b.y, b.y + b.h) : b.y >= a.y + a.h && crosses(a.x, a.x + a.w, b.x, b.x + b.w);
    const out = [], queue = [from];
    while (queue.length > 0) {
        const a = queue.shift();
        for (const o of others) {
            if (!out.includes(o) && past(a, o.r)) {
                out.push(o);
                queue.push(o.r);
            }
        }
    }
    return out;
}

// The others placed after `old` becomes `now` with moves dx and dy.
function shifted(monitors, old, now, dx, dy) {
    const before = logical(old), after = logical(now);
    const others = monitors.filter(m => m.name !== old.name).map(m => ({ m: m, r: rect(m), x: m.x, y: m.y }));
    if (dx !== 0)
        for (const o of chain(others, { x: old.x, y: old.y, w: before.w, h: Math.max(before.h, after.h) }, true))
            o.x += dx;
    if (dy !== 0)
        for (const o of chain(others, { x: old.x, y: old.y, w: Math.max(before.w, after.w), h: before.h }, false))
            o.y += dy;
    return others;
}

function overlaps(rects) {
    return rects.some((a, i) => rects.some((b, j) => j > i && overlap(a, b)));
}

// The other monitors moved by the change from `old`'s size to `now`'s
// (both as Hyprland reported them): those right of it in its band, and
// on along the monitors that touch a moved one, by the change in width;
// those below likewise by the change in height. Closing a gap that would
// overlap another monitor (a shrink in a 2x2 grid) is given up: they are
// then only pushed away, never pulled in, and a gap stays.
function neighbours(monitors, old, now) {
    const before = logical(old), after = logical(now);
    const dx = after.w - before.w, dy = after.h - before.h;
    const self = Object.assign({ x: old.x, y: old.y }, after);
    let placed = shifted(monitors, old, now, dx, dy);
    if (overlaps([self].concat(placed.map(o => Object.assign({}, o.r, { x: o.x, y: o.y })))))
        placed = shifted(monitors, old, now, Math.max(dx, 0), Math.max(dy, 0));
    return placed.filter(o => o.x !== o.m.x || o.y !== o.m.y).map(o => Object.assign({}, o.m, { x: o.x, y: o.y }));
}

// The refresh rates mode list `modes` offers at w x h, highest first,
// whole hertz apart.
function ratesAt(modes, w, h) {
    const size = w + "x" + h + "@";
    const found = [];
    for (const mode of modes ?? []) {
        if (!mode.startsWith(size))
            continue;
        const r = parseFloat(mode.slice(size.length));
        if (!isNaN(r) && !found.some(f => Math.round(f) === Math.round(r)))
            found.push(r);
    }
    return found.sort((a, b) => b - a);
}

// The refresh rates its current resolution offers, highest first, whole
// hertz apart, at most `max` (the current one always among them).
function rates(m, max) {
    const found = ratesAt(m.availableModes, m.width, m.height);
    const current = found.find(f => Math.round(f) === Math.round(m.refreshRate)) ?? m.refreshRate;
    const kept = found.slice(0, max);
    if (kept.length > 0 && !kept.includes(current)) {
        kept[kept.length - 1] = current;
        kept.sort((a, b) => b - a);
    }
    return kept.length > 0 ? kept : [m.refreshRate];
}

function bySize(a, b) {
    return b.w * b.h - a.w * a.h || b.w - a.w;
}

// The resolutions its modes list, largest first: [{ key: "2560x1440", w, h }].
function reported(m) {
    const out = [];
    for (const mode of m.availableModes ?? []) {
        const found = /^(\d+)x(\d+)@/.exec(mode);
        if (found && !out.some(o => o.key === found[1] + "x" + found[2]))
            out.push({ key: found[1] + "x" + found[2], w: Number(found[1]), h: Number(found[2]) });
    }
    return out.sort(bySize);
}

// Its resolutions, largest first: [{ key, w, h, native }], native the
// size of its first mode (the kernel lists the EDID's preferred mode
// first, and Hyprland keeps that order), and the one in use among them
// even when a rule set a mode it does not list (a custom mode, or a
// headless output).
function resolutions(m) {
    const first = /^(\d+x\d+)@/.exec((m.availableModes ?? [])[0] ?? "");
    const out = reported(m).map(r => Object.assign(r, { native: !!first && r.key === first[1] }));
    const key = m.width + "x" + m.height;
    if (!out.some(o => o.key === key))
        out.push({ key: key, w: m.width, h: m.height, native: false });
    return out.sort(bySize);
}

// The mode in use ("640x480") when the monitor's EDID was not read, or "":
// it has modes but no make or model (aquamarine fills them only from a
// parsed EDID), and none above the kernel's no-EDID modes (VESA up to
// 1024x768). Only a re-probe of its connection brings its modes back.
function lost(m) {
    const all = reported(m);
    if (all.length === 0 || (m.make ?? "") !== "" || (m.model ?? "") !== "")
        return "";
    return all.every(r => r.w <= 1024 && r.h <= 768) ? m.width + "x" + m.height : "";
}

// The change that puts `m` at resolution `key`: its refresh rate kept when
// that resolution has it, else its highest; its scale moved to the
// nearest one the new mode divides into whole pixels.
function modeChange(m, key) {
    const r = resolutions(m).find(o => o.key === key);
    if (!r)
        return null;
    const offered = ratesAt(m.availableModes, r.w, r.h);
    const same = offered.find(f => Math.round(f) === Math.round(m.refreshRate));
    return {
        width: r.w,
        height: r.h,
        refreshRate: same ?? offered[0] ?? m.refreshRate,
        scale: cleanScale(r.w, r.h, m.scale)
    };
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
    if (got.width !== asked.width || got.height !== asked.height)
        return "Hyprland kept " + got.width + "x" + got.height + " on " + asked.name + ".";
    if (Math.abs(got.scale - asked.scale) > 1e-3)
        return "Hyprland used " + Math.round(got.scale * 100) + "% on " + asked.name + " instead.";
    if (Math.round(got.refreshRate) !== Math.round(asked.refreshRate))
        return "Hyprland kept " + Math.round(got.refreshRate) + " Hz on " + asked.name + ".";
    return "";
}
