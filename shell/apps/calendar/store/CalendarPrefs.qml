// The store's preference writes: Isla's choices in state.json (default and hidden accounts, calendar visibility, colour and account marks).
import QtQuick
import qs.services.state

// CalendarAccounts builds on it; the helper learns the choices there.
QtObject {
    // CalendarStore: account(), saved().
    required property var store

    readonly property var prefs: IslaState.calendarPrefs

    function pref(key, value) {
        IslaState.setIslandPref("calendar" + key.charAt(0).toUpperCase() + key.slice(1), value);
    }

    function setDefault(accountId) {
        pref("default", accountId);
        const a = store.account(accountId);
        if (a)
            store.saved(qsTrId("calendar.calendarPrefs.newEventsGoTo").arg(a.label));
    }

    function setHidden(accountId, hidden) {
        const ids = (prefs.hidden || []).filter(id => id !== accountId);
        if (hidden)
            ids.push(accountId);
        pref("hidden", ids);
        const a = store.account(accountId);
        if (a && hidden)
            store.saved(qsTrId("calendar.calendarPrefs.hiddenInIsla").arg(a.label));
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
