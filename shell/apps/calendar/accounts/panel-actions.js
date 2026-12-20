// What the accounts panel does on a click: show or hide a calendar, fix an account's state, make one the default, the account menu's actions, the disconnect confirmation, Esc. `panel` is the AccountsPanel, `store` the CalendarStore.
.pragma library

function toggleCal(store, calendarId) {
    const c = store.calendar(calendarId);
    const a = c ? store.account(c.accountId) : null;
    if (!c || !a)
        return;
    if (a.hidden) {
        store.setHidden(a.id, false);
        if (!c.visible)
            store.setCalendarVisible(c.id, true);
    } else {
        store.setCalendarVisible(c.id, !c.visible);
    }
}

function fix(panel, store, a) {
    if (a.state === "reauth") {
        store.openPanel(a.id);
        if (!panel.inApp)
            panel.navigate("connect", a.id);
    } else if (a.state === "blocked" || a.state === "ics") {
        panel.navigate(a.state, a.id);
    } else if (a.state === "calendarOff") {
        store.openPanel(a.id);
    } else {
        store.refresh();
    }
}

function setDefault(panel, store, accountId) {
    panel.menuFor = "";
    panel.defMenu = false;
    store.setDefault(accountId);
    const a = store.account(accountId);
    if (panel.inApp && a)
        panel.view.toast("New events go to " + a.label);
}

function menuAction(panel, store, a, what) {
    panel.menuFor = "";
    if (what === "default")
        panel.setDefault(a.id);
    else if (what === "reauth" && a.state === "reauth")
        panel.fix(a);
    else if (what === "reauth" || what === "goa")
        store.openPanel(a.id);
    else if (what === "disconnect")
        panel.confirmDisconnect(a.id);
}

function confirmDisconnect(panel, accountId) {
    panel.menuFor = "";
    if (panel.inApp) {
        panel.view.sheetData = accountId;
        panel.view.sheet = "disconnect";
    } else {
        panel.confirming = accountId;
    }
}

// A new Google account with its Calendar on joins at once while waiting.
function accountsMoved(panel) {
    if (!panel.waiting)
        return;
    const known = panel.seen.split(",");
    const fresh = panel.accounts.find(a => known.indexOf(a.id) < 0 && !a.connected && a.state !== "calendarOff");
    if (fresh) {
        panel.waiting = false;
        panel.show(fresh.id);
    }
}

function dismiss(panel) {
    if (panel.confirming !== "")
        panel.confirming = "";
    else if (panel.menuFor !== "" || panel.defMenu || panel.picking !== "") {
        panel.menuFor = "";
        panel.defMenu = false;
        panel.picking = "";
    } else
        panel.done();
}
