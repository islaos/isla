// The Focus glance's words per state (blocked, paused, unlocking, off), shared by its row, bubble, card and quick actions.
.pragma library

// `f` is the Focus singleton and `u` FocusUnlock (qs.services.focus).
function state(f, u) {
    if (u.running)
        return "unlocking";
    if (f.active)
        return "on";
    return f.paused ? "paused" : "off";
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
        return "until " + f.windowEnd;
    case "paused":
        return "paused " + clock(f.pauseLeft);
    }
    return "Off";
}

function count(n, one, many) {
    return n + " " + (n === 1 ? one : many);
}

// "3 sites and 1 app blocked", "Nothing blocked yet".
function blocked(f) {
    const parts = [];
    if (f.sites.length > 0)
        parts.push(count(f.sites.length, "site", "sites"));
    if (f.apps.length > 0)
        parts.push(count(f.apps.length, "app", "apps"));
    return parts.length > 0 ? parts.join(" and ") + " blocked" : "Nothing blocked yet";
}

// The blocked sites and apps by name, the first few: "x.com, reddit.com,
// Discord and 2 more".
function names(f) {
    const all = f.sites.concat(f.apps.map(a => a.name));
    if (all.length <= 4)
        return all.join(", ");
    return all.slice(0, 3).join(", ") + " and " + (all.length - 3) + " more";
}

function title(f, u) {
    switch (state(f, u)) {
    case "unlocking":
        return "Unlocking in " + clock(u.left);
    case "on":
        return "Focus until " + f.windowEnd;
    case "paused":
        return "Paused, " + clock(f.pauseLeft) + " left";
    }
    return "Focus is off";
}

// The next moment the block goes up from `now` (a Date), or null when no
// day is on.
function nextStart(schedule, now) {
    const [h, m] = schedule.start.split(":").map(n => parseInt(n, 10));
    for (let i = 0; i < 8; i++) {
        const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + i, h, m);
        const iso = d.getDay() === 0 ? 7 : d.getDay();
        if (d > now && schedule.days.includes(iso))
            return d;
    }
    return null;
}

// Whole days from `now` to `d`: 0 today, 1 tomorrow.
function daysAhead(d, now) {
    const a = new Date(now.getFullYear(), now.getMonth(), now.getDate());
    const b = new Date(d.getFullYear(), d.getMonth(), d.getDate());
    return Math.round((b - a) / 86400000);
}
