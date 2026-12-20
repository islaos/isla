// The model's rebuild: the helper's raw accounts, calendars and snapshots into the island's shapes, once per change.
.import "../lib/shape.js" as Shape
.import "../lib/disguise.js" as Disguise

// `complete`: the accounts known, and each connected one that syncs,
// or has a disk cache the helper sends on start whatever its state
// (`syncedAt`), with its snapshot and, when shown, its calendars.
function isComplete(model, accs) {
    if (!model.helperReady || !model.accountsKnown || !model.accountsSet || (model.fake && !model.prefs.setUp))
        return false;
    const owing = accs.filter(a => a.connected && (a.state === "ok" || a.state === "ics" || a.syncedAt));
    return owing.every(a => model.snapshots[a.id] && (a.hidden || model.rawCalendars[a.id] !== undefined));
}

function prefsOf(prefs) {
    return {
        connected: prefs.accounts || [],
        hidden: prefs.hidden || [],
        defaultId: prefs.defaultId || "",
        labels: prefs.labels || {},
        colors: prefs.colors || {},
        shown: prefs.shown || {}
    };
}

// `tint(hue)` makes a calendar colour legible for the active theme.
function run(model, tint) {
    const p = prefsOf(model.prefs);
    const demo = model.demo;
    const real = Shape.accounts(model.rawAccounts, p);
    const accs = demo ? Disguise.accounts(real) : real;
    const cals = [];
    for (const a of accs)
        for (const c of model.rawCalendars[a.id] || []) {
            const cal = Shape.calendar(c, a, p, tint);
            cals.push(demo ? Disguise.calendar(cal, a) : cal);
        }
    model.mask = demo ? Disguise.mask(real, accs) : null;
    model.accounts = accs;
    model.calendars = cals;
    model.shown = model.derived.shown(accs, cals);
    model.complete = isComplete(model, accs);
    model.events = model.derived.build(accs, cals, model.snapshots, model.shape, model.mask ? Disguise.spread : null);
    model.revision++;
    const held = model.waiting;
    model.waiting = [];
    for (const raw of held)
        model.announce(raw);
}

// One raw event in the island's shape (no overlaps), or null when its
// calendar or account is unknown. In demo mode with the title the
// list shows (Disguise.spread).
function shapeOne(model, raw) {
    const cal = model.calendars.find(c => c.id === raw.calendar && c.accountId === raw.account);
    const acc = model.accounts.find(a => a.id === raw.account);
    const e = cal && acc ? model.shape(raw, cal, acc) : null;
    const shown = model.mask && e ? model.events.find(x => x.id === e.id) : null;
    if (shown)
        e.title = shown.title;
    return e;
}
