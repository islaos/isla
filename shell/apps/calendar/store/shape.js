// Turns the helper's accounts, calendars and events (PROTOCOL.md) into the island's shapes (docs/calendar-provider.md).
.pragma library

const GLYPHS = {
    "briefcase_outline": 0xF0814,
    "account_outline": 0xF0013,
    "account_multiple": 0xF000E,
    "home_outline": 0xF06A1,
    "cake": 0xF00EB,
    "star_outline": 0xF04D2,
    "cal_blank": 0xF00EE
};

function glyph(name) {
    return String.fromCodePoint(GLYPHS[name] || GLYPHS.cal_blank);
}

function isGmail(email) {
    return /@(gmail|googlemail)\.com$/i.test(email);
}

// Accounts in the helper's order, with Isla's own choices (`prefs`:
// connected, hidden, defaultId, labels {id: {label, glyph}}). The first
// Workspace account is "Work", the first Gmail one "Personal", others
// the address' user.
function accounts(raw, prefs) {
    const used = {};
    const list = raw.map(a => {
        const own = prefs.labels[a.id] || {};
        const work = a.kind === "workspace";
        const base = work ? "Work" : isGmail(a.email) ? "Personal" : "";
        const label = own.label || (base && !used[base] ? base : a.email.split("@")[0]);
        used[label] = true;
        const glyphName = own.glyph || (work ? "briefcase_outline" : "account_outline");
        return {
            id: a.id,
            email: a.email,
            kind: a.kind,
            label: label,
            glyph: glyph(glyphName),
            glyphName: glyphName,
            connected: prefs.connected.includes(a.id),
            hidden: prefs.hidden.includes(a.id),
            isDefault: false,
            state: a.state || "ok",
            reason: a.reason || "",
            syncedAt: a.syncedAt ? new Date(a.syncedAt) : null,
            ics: !!a.ics
        };
    });
    const on = list.filter(a => a.connected);
    const def = on.find(a => a.id === prefs.defaultId) || on.find(a => a.kind === "workspace") || on[0];
    if (def)
        def.isDefault = true;
    return list;
}

function calendarGlyph(c, account) {
    if (c.primary)
        return account.glyphName;
    if (/#contacts@|birthday/i.test(c.id) || /^(anivers|birthdays)/i.test(c.name))
        return "cake";
    if (/#holiday@/i.test(c.id) || /^(feriados|holidays)/i.test(c.name))
        return "star_outline";
    return "cal_blank";
}

// One calendar; `legible` makes a hue legible on the theme
// (Theme.legibleTint), `prefs` has colors {id: hex}
// and shown {id: bool} (Isla's eye toggles over Google's own checkbox).
function calendar(c, account, prefs, legible) {
    const own = prefs.colors[c.id] || "";
    const writable = (c.accessRole === "owner" || c.accessRole === "writer") && account.state === "ok";
    const shown = prefs.shown[c.id];
    return {
        id: c.id,
        accountId: account.id,
        name: c.name,
        color: String(legible(own || c.color)),
        googleColor: c.color,
        accessRole: c.accessRole,
        primary: !!c.primary,
        visible: shown === undefined ? c.selected !== false : shown,
        writable: writable,
        readOnly: !writable,
        glyph: glyph(calendarGlyph(c, account)),
        defaultReminders: (c.defaultReminders || []).filter(r => r.method === "popup").map(r => r.minutes)
    };
}
