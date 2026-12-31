// The Profiles page's pure parts: a row's summary, the toasts' words, the keyboard stops and which games use a profile.
.pragma library
.import "../../../../control/display/levels/words.js" as Words

function brightness(v, max) {
    return v.brightness === undefined
        ? []
        : [qsTrId("settings.profilesPage.brightness").arg(Math.round((v.brightness * 100) / max))];
}

// The game mode when one is on, else the preset unless it is the user's own.
function picture(v) {
    if (v.gameMode !== undefined && v.gameMode !== "off")
        return [qsTrId("settings.profilesPage.gameMode").arg(Words.choice("gameMode", v.gameMode))];
    return v.colorPreset !== undefined && v.colorPreset !== "user" ? [Words.choice("colorPreset", v.colorPreset)] : [];
}

function lowBlue(v) {
    return v.lowBlue === undefined || v.lowBlue === "off"
        ? []
        : [qsTrId("settings.profilesPage.lowBlue").arg(Words.choice("lowBlue", v.lowBlue).toLowerCase())];
}

// The first monitor's.
function monitorParts(values, known) {
    const key = Object.keys(values).find((k) => k.startsWith("monitor:"));
    if (!key) return [];
    const v = values[key];
    return brightness(v, known[key]?.brightness?.max ?? 100).concat(picture(v), lowBlue(v));
}

function deviceParts(values) {
    const all = Object.keys(values)
        .filter((k) => !k.startsWith("monitor:"))
        .map((k) => values[k]);
    const mouse = all.find((v) => v.dpi !== undefined || v.reportRate !== undefined) ?? {};
    const parts = [];
    if (mouse.dpi !== undefined) parts.push(mouse.dpi + " DPI"); // i18n: not text
    if (mouse.reportRate !== undefined) parts.push(String(mouse.reportRate).replace("hz", "") + " Hz"); // i18n: not text
    return parts;
}

// "For every game, Hades. On. Brightness 80, 800 DPI".
function line(profile, known, games, everyGame, on) {
    const names = (everyGame ? [qsTrId("settings.profilesPage.everyGame")] : []).concat(games);
    const used = names.length ? qsTrId("settings.profilesPage.forGames").arg(names.join(", ")) + " " : "";
    const lit = on ? qsTrId("settings.profilesPage.on") + " " : "";
    return used + lit + monitorParts(profile.values, known).concat(deviceParts(profile.values)).join(", ");
}

// Top to bottom: each profile's name, Apply while it is off, its two actions while open; then the new one.
function stops(list, open, applied, naming) {
    const out = [];
    for (const p of list) {
        out.push({ kind: "open", id: p.id });
        if (applied !== p.id) out.push({ kind: "apply", id: p.id });
        if (open === p.id) out.push({ kind: "over", id: p.id }, { kind: "delete", id: p.id });
    }
    return out.concat(naming ? [{ kind: "name" }, { kind: "save" }, { kind: "cancel" }] : [{ kind: "new" }]); // i18n: not text
}

function used(id, rules, exceptions) {
    return {
        everyGame: rules.fallback === id,
        games: exceptions.filter((e) => rules.choiceOf(e) === id).map((e) => e.name),
    };
}

function applied(name, skipped) {
    if (skipped.some((s) => s.id === "dpi" || s.id === "reportRate"))
        return qsTrId("settings.profilesPage.appliedDpiLeft");
    return skipped.length
        ? qsTrId("settings.profilesPage.appliedSomeLeft")
        : qsTrId("settings.profilesPage.profileApplied").arg(name);
}

function deleted(name, used) {
    return (used ? qsTrId("settings.profilesPage.deletedInUse") : qsTrId("settings.profilesPage.deleted")).arg(name);
}
