// Where a new event can go: the default calendar, the account and calendar picker's rows, and the conflict line's text.
.pragma library
.import "../core/dates.js" as Dates
.import "../../../services/i18n/fill.js" as Fill

function accountOk(a) {
    return !!a && a.connected && a.state === "ok";
}

function writableOf(store, accountId) {
    return store.calendars.filter(
        (c) => c.accountId === accountId && (c.accessRole === "owner" || c.accessRole === "writer")
    );
}

// The default account's primary calendar (or its first writable one).
function defaultCalendar(store) {
    const accs = store.connected;
    const acc = accs.find((a) => a.isDefault && accountOk(a)) || accs.find(accountOk) || accs[0];
    if (!acc) return null;
    const cals = writableOf(store, acc.id);
    return cals.find((c) => c.primary) || cals[0] || null;
}

function defaultCalendarId(store) {
    const c = defaultCalendar(store);
    return c ? c.id : "";
}

// Why an account cannot take new events, as the picker's hint.
function blockedHint(a) {
    if (a.state === "reauth") return qsTr("reconnect");
    if (a.state === "blocked") return qsTr("blocked");
    return qsTr("read only");
}

// PickMenu rows grouped by connected account: header, its writable
// calendars (disabled with the reason when the account is not ok), then a
// foot naming the read-only calendars. `pick(calendar)` runs on choice.
function pickerRows(store, currentId, pick) {
    const rows = [];
    const def = defaultCalendar(store);
    store.connected.forEach((a, i) => {
        if (i)
            rows.push({
                separator: true,
            });
        rows.push({
            title: a.label,
            sub: a.email,
            glyph: a.glyph,
        });
        const ok = accountOk(a);
        for (const c of writableOf(store, a.id))
            rows.push({
                text: c.name,
                dot: c.color,
                tag: def && c.id === def.id ? qsTr("Default") : "",
                checked: c.id === currentId,
                enabled: ok,
                hint: ok ? "" : blockedHint(a),
                action: () => pick(c),
            });
    });
    const connectedIds = store.connected.map((a) => a.id);
    const ro = store.calendars
        .filter((c) => connectedIds.includes(c.accountId) && c.accessRole !== "owner" && c.accessRole !== "writer")
        .map((c) => c.name);
    const only = ro.length === 1 ? qsTr("%1 is read only.") : qsTr("%1 are read only.");
    const tail = ro.length ? " " + only.arg(ro.join(qsTr(" and "))) : "";
    rows.push({
        foot: qsTr("New events go to the default account.") + tail,
    });
    return rows;
}

// No overlap.
var none = {
    hit: false,
    text: "",
};

// Other events overlapping [start, end): { hit: bool, text }. `skip` drops
// the event being edited (and its series when it repeats).
function conflict(store, start, end, skip) {
    const probe = {
        id: skip ? skip.id : "",
        start: start,
        end: end,
        allDay: false,
    };
    const list = store
        .conflicts(probe)
        .filter(
            (x) =>
                !skip || (x.id !== skip.id && !(skip.recurringEventId && x.recurringEventId === skip.recurringEventId))
        );
    if (!list.length)
        return {
            hit: false,
            text: qsTr("Free at this time"),
        };
    const first = list[0];
    const parts = [Dates.short(first.title), first.accountLabel, list.length - 1];
    return {
        hit: true,
        text: Fill.fill(list.length > 1 ? qsTr("Overlaps %1 (%2) and %3 more") : qsTr("Overlaps %1 (%2)"), parts),
    };
}

// Selects a just-written event once the store has it (the patch may land
// a revision later than the write's callback).
function selectWhenReady(store, view, id) {
    if (store.find(id)) return view.select(id);
    const once = () => {
        if (!store.find(id)) return;
        store.revisionChanged.disconnect(once);
        view.select(id);
    };
    store.revisionChanged.connect(once);
}
