// The store's account actions: GOA panel and scan, connect, default, hide, calendar visibility and colour, account marks, ICS.
import QtQuick
import qs.services.state

// Isla's choices live in state.json (IslaState.calendarPrefs, written
// through setIslandPref); the helper learns the connected accounts with
// `setAccounts` whenever they change. In fake mode, until the choice is
// made once, every account the helper knows is connected.
QtObject {
    id: ctl

    // CalendarStore: account(), saved().
    required property var store
    required property var core
    required property var model

    readonly property var prefs: IslaState.calendarPrefs
    readonly property string wanted: JSON.stringify(prefs.accounts || [])

    onWantedChanged: push()

    function pref(key, value) {
        IslaState.setIslandPref("calendar" + key.charAt(0).toUpperCase() + key.slice(1), value);
    }

    // Tells the helper which accounts to sync, and reads their calendars.
    function push() {
        if (!model.helperReady)
            return;
        const on = prefs.accounts || [];
        core.request("setAccounts", {
            on: on
        }, ok => {
            if (ok) {
                model.accountsSet = true;
                model.changed();
            }
        });
        for (const id of on)
            core.request("calendars", {
                account: id
            }, (ok, r) => {
                if (ok)
                    model.setCalendars(id, r.calendars);
            });
    }

    // The helper is up: its accounts, then the sync of the connected ones.
    function start() {
        scan(list => {
            if (model.fake && !prefs.setUp && list.length > 0) {
                pref("accounts", list.map(a => a.id));
                pref("setUp", true);
            }
            push();
        });
    }

    function scan(cb) {
        core.request("accounts", {}, (ok, r) => {
            if (ok)
                model.setAccounts(r.accounts);
            if (cb)
                Qt.callLater(() => cb(model.accounts));
        });
    }

    function openPanel(accountId) {
        core.request("openPanel", accountId ? {
            account: accountId
        } : {}, null);
    }

    function setConnected(accountId, on) {
        const ids = (prefs.accounts || []).filter(id => id !== accountId);
        if (on)
            ids.push(accountId);
        pref("accounts", ids);
        pref("setUp", true);
        const a = store.account(accountId);
        if (a && !on)
            store.saved(a.label + " disconnected from Isla");
    }

    function setDefault(accountId) {
        pref("default", accountId);
        const a = store.account(accountId);
        if (a)
            store.saved("New events go to " + a.label);
    }

    function setHidden(accountId, hidden) {
        const ids = (prefs.hidden || []).filter(id => id !== accountId);
        if (hidden)
            ids.push(accountId);
        pref("hidden", ids);
        const a = store.account(accountId);
        if (a && hidden)
            store.saved(a.label + " hidden in Isla");
    }

    function setCalendarVisible(calendarId, visible) {
        pref("shown", Object.assign({}, prefs.shown, {
            [calendarId]: visible
        }));
    }

    function setCalendarColor(calendarId, color) {
        const colors = Object.assign({}, prefs.colors);
        if (color)
            colors[calendarId] = String(color);
        else
            delete colors[calendarId];
        pref("colors", colors);
    }

    // The account's mark: its label and glyph name ("" keeps the default).
    function setLabel(accountId, label, glyphName) {
        const labels = Object.assign({}, prefs.labels);
        labels[accountId] = {
            label: label || "",
            glyph: glyphName || ""
        };
        pref("labels", labels);
    }

    function setIcs(accountId, url, cb) {
        core.request("ics", {
            account: accountId,
            url: url
        }, (ok, r, message) => {
            const a = store.account(accountId);
            if (ok && a)
                store.saved(a.label + " is read only (ICS)");
            if (cb)
                cb(ok, ok ? r : {
                    error: r,
                    message: message
                });
        });
    }

    function clearIcs(accountId) {
        core.request("icsClear", {
            account: accountId
        }, null);
    }

    // Settings back to a first run (dev reset).
    function reset() {
        for (const key of ["accounts", "hidden"])
            pref(key, []);
        for (const key of ["shown", "colors", "labels"])
            pref(key, {});
        pref("default", "");
        pref("setUp", false);
    }
}
