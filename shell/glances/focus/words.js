// The Focus glance's words per state (blocked, paused, unlocking, off), shared by its row, bubble, card and quick actions.
.pragma library
.import "../../services/i18n/fill.js" as Fill

// `f` is the Focus singleton and `u` FocusUnlock (qs.services.focus).
function state(f, u) {
    if (u.running) return "unlocking"; // i18n: not text
    if (f.active) return "on"; // i18n: not text
    return f.paused ? "paused" : "off"; // i18n: not text
}

// "4:05" from seconds.
function clock(sec) {
    const s = Math.max(0, Math.round(sec));
    return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0");
}

// The word after "Focus" in the pill, the bubble and the menu head.
function short(f, u) {
    switch (state(f, u)) {
        case "unlocking":
            return clock(u.left);
        case "on":
            return qsTrId("glances.words.until").arg(f.windowEnd);
        case "paused":
            return qsTrId("glances.words.paused").arg(clock(f.pauseLeft));
    }
    return qsTrId("glances.words.off");
}

// "3 sites and 1 app blocked", "Nothing blocked yet".
function blocked(f) {
    const sites = f.sites.length;
    const apps = f.apps.length;
    if (sites && apps)
        return Fill.fill(qsTrId("glances.words.andBlocked"), [
            qsTrId("glances.words.nSiteS", sites),
            qsTrId("glances.words.nAppS", apps),
        ]);
    if (sites) return qsTrId("glances.words.nSiteSBlocked", sites);
    return apps ? qsTrId("glances.words.nAppSBlocked", apps) : qsTrId("glances.words.nothingBlockedYet");
}

// The blocked sites and apps by name, the first few: "x.com, reddit.com,
// Discord and 2 more".
function names(f) {
    const all = f.sites.concat(f.apps.map((a) => a.name));
    if (all.length <= 4) return all.join(", ");
    return qsTrId("glances.words.andNMore", all.length - 3).arg(all.slice(0, 3).join(", "));
}

function title(f, u) {
    switch (state(f, u)) {
        case "unlocking":
            return qsTrId("glances.words.unlockingIn").arg(clock(u.left));
        case "on":
            return qsTrId("glances.words.focusUntil").arg(f.windowEnd);
        case "paused":
            return qsTrId("glances.words.pausedLeft").arg(clock(f.pauseLeft));
    }
    return qsTrId("glances.words.focusIsOff");
}

// The next moment the block goes up from `now` (a Date), or null when no
// day is on.
function nextStart(schedule, now) {
    const [h, m] = schedule.start.split(":").map((n) => parseInt(n, 10));
    for (let i = 0; i < 8; i++) {
        const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i, h, m);
        const iso = d.getDay() === 0 ? 7 : d.getDay();
        if (d > now && schedule.days.includes(iso)) return d;
    }
    return null;
}

// Whole days from `now` to `d`: 0 today, 1 tomorrow.
function daysAhead(d, now) {
    const a = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const b = new Date(d.getFullYear(), d.getMonth(), d.getDate());
    return Math.round((b - a) / 86400000);
}
