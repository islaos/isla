// Monitor rule lines and replies: a monitor's full `hl.monitor` rule, the mirrored name, and hyprctl batch checks.
.pragma library
.import "monitors.js" as Layout

function rate(r) {
    return Math.round(r * 100) / 100;
}

function scaleText(s) {
    return String(Math.round(s * 1e6) / 1e6);
}

// The colour management fields: a preset other than sRGB, and the SDR
// brightness and saturation an HDR preset takes.
function colorFields(m) {
    const preset = m.colorManagementPreset;
    if (!preset || preset === "srgb") return [];
    const out = ["cm = " + JSON.stringify(preset)];
    if (/hdr/.test(preset) && typeof m.sdrBrightness === "number")
        out.push("sdrbrightness = " + String(m.sdrBrightness));
    if (/hdr/.test(preset) && typeof m.sdrSaturation === "number")
        out.push("sdrsaturation = " + String(m.sdrSaturation));
    return out;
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
        "scale = " + scaleText(m.scale),
    ];
    if (m.transform) fields.push("transform = " + String(m.transform));
    const mirrored = mirrorName(m, all);
    if (mirrored !== "") fields.push("mirror = " + JSON.stringify(mirrored));
    if (/2101010/.test(m.currentFormat ?? "")) fields.push("bitdepth = 10");
    if (m.vrr) fields.push("vrr = 1");
    fields.push(...colorFields(m));
    return "hl.monitor({ " + fields.join(", ") + " })";
}

function mirrorName(m, all) {
    const id = m.mirrorOf;
    if (id === undefined || id === null || id === "none" || id === "") return "";
    const target = (all ?? []).find((o) => String(o.id) === String(id));
    return target ? target.name : "";
}

// The rules for asking `old` to become `asked`: `lines` to write and
// `restore` (the monitors as they were) to remember. The neighbours move
// in the same batch, by the size asked; when they step away (it grows)
// they go first, so Hyprland never lays out an overlap and never warns
// about one. The way back runs the other way round: undoing a shrink
// grows it, so then its neighbours step back out first.
function plan(all, old, asked) {
    const ahead = Layout.neighbours(all, old, asked);
    const before = ahead.map((m) => all.find((a) => a.name === m.name));
    const grows = ahead.some((m, i) => m.x > before[i].x || m.y > before[i].y);
    const mine = [line(asked, all)],
        theirs = ahead.map((m) => line(m, all));
    return {
        restore: grows ? [old].concat(before) : before.concat([old]),
        lines: grows ? theirs.concat(mine) : mine.concat(theirs),
    };
}

// The saved rules `kept` plus those of the monitors in `before` not yet in them.
function remembered(kept, before, all) {
    const fresh = before.filter((m) => !kept.some((l) => l.includes("output = " + JSON.stringify(m.name))));
    return kept.concat(fresh.map((m) => line(m, all)));
}

// hyprctl --batch exits 0 whatever happened, its replies run together
// ("okok"): every one has to be "ok".
function allOk(out) {
    return out.trim() !== "" && out.replace(/ok/g, "").trim() === "";
}

// What the monitor reported differs from what was asked: its words, or "".
function mismatch(asked, got) {
    if (!got) return qsTr("Hyprland lost the monitor %1.").arg(asked.name);
    if (got.width !== asked.width || got.height !== asked.height)
        return qsTr("Hyprland kept %1 on %2.")
            .arg(got.width + "x" + got.height)
            .arg(asked.name);
    if (Math.abs(got.scale - asked.scale) > 1e-3)
        return qsTr("Hyprland used %1% on %2 instead.")
            .arg(Math.round(got.scale * 100))
            .arg(asked.name);
    if (Math.round(got.refreshRate) !== Math.round(asked.refreshRate))
        return qsTr("Hyprland kept %1 Hz on %2.").arg(Math.round(got.refreshRate)).arg(asked.name);
    return "";
}
