// The helper's events folded into the model (PROTOCOL.md): accounts, calendars, snapshots, sync and connectivity.

function setAccounts(model, list) {
    model.rawAccounts = list || [];
    model.accountsKnown = true;
    model.changed();
}

function setCalendars(model, accountId, list) {
    model.rawCalendars = Object.assign({}, model.rawCalendars, {
        [accountId]: list || [],
    });
    model.changed();
}

// One account's snapshot; the `view` it changes comes next and rebuilds.
function setSnapshot(model, m) {
    model.snapshots = Object.assign({}, model.snapshots, {
        [m.account]: {
            from: m.from,
            to: m.to,
            events: m.events || [],
        },
    });
}

function synced(model, m) {
    model.rawAccounts = model.rawAccounts.map((a) =>
        a.id === m.account
            ? Object.assign({}, a, {
                  syncedAt: m.at,
              })
            : a
    );
    model.synced(m.account);
    return model.changed();
}

function handle(model, m) {
    switch (m.event) {
        case "accountsChanged":
            return setAccounts(model, m.accounts);
        case "calendars":
            return setCalendars(model, m.account, m.calendars);
        case "snapshot":
            return setSnapshot(model, m);
        case "synced":
            return synced(model, m);
        case "offline":
            model.offline = true;
            model.offlineSince = m.since || 0;
            return;
        case "online":
            model.offline = false;
            return;
        case "invite":
            return Qt.callLater(() => model.announce(m.invite));
        default:
            if (model.derived.handle(m)) model.changed();
    }
}

// The first account problem, else offline with the time of the data.
function notice(connected, offline, offlineSince) {
    for (const a of connected)
        if (a.state === "reauth" || a.state === "blocked" || a.state === "ics")
            return {
                kind: a.state,
                account: a.label,
                accountId: a.id,
                at: a.syncedAt,
            };
    return offline
        ? {
              kind: "offline",
              account: "",
              accountId: "",
              at: offlineSince > 0 ? new Date(offlineSince) : null,
          }
        : null;
}
