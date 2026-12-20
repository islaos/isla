pragma Singleton

// Focus's config.json, the user's half: the schedule, sites, apps and time off the Settings page edits, saved at once; inside the window only edits that block more go through, and time off.
import QtQuick
import Quickshell
import Quickshell.Io
import "focus.js" as Rules
import "focus-dates.js" as Dates

// focus-apply (root) reads it on every change. Adding always goes
// through; removing a site or app, dropping a day, starting later or
// ending earlier waits for the window to end (`Focus.locked`). Root
// enforces the same during the window (its locked.json), so an edit by
// hand changes nothing either. Each edit returns true when it saved.
Singleton {
    id: root

    // As Rules.sane reads it: the defaults until the file is read.
    property var config: Rules.defaults()
    readonly property var schedule: config.schedule
    readonly property var sites: config.sites
    readonly property var apps: config.apps
    readonly property string offUntil: config.offUntil
    readonly property bool canNarrow: !Focus.locked

    function save(next) {
        if (next === config || Focus.locked && Rules.narrows(config, next))
            return false;
        config = next;
        file.setText(JSON.stringify(next, null, 2) + "\n");
        return true;
    }

    // A typed site; "" when it is not a domain.
    function domain(text) {
        return Rules.domain(text);
    }

    function addSite(text) {
        return save(Rules.withSite(config, text));
    }

    function removeSite(site) {
        return save(Rules.withoutSite(config, site));
    }

    function hasApp(cls) {
        return Rules.hasApp(config, cls);
    }

    function appClass(text) {
        return Rules.appClass(text);
    }

    function addApp(name, cls) {
        return save(Rules.withApp(config, name, cls));
    }

    function removeApp(cls) {
        return save(Rules.withoutApp(config, cls));
    }

    function setDay(day, on) {
        return save(Rules.withDay(config, day, on));
    }

    // `key` is "start" or "end", `hm` "HH:mm".
    function setTime(key, hm) {
        return save(Rules.withTime(config, key, hm));
    }

    // Time off through `iso` ("YYYY-MM-DD", the last day off); "" ends it.
    // Goes through inside the window too: root lifts the block for it.
    function setOffUntil(iso) {
        return save(Rules.withOffUntil(config, iso));
    }

    // Day helpers for the time off field ("YYYY-MM-DD" strings).
    function today() {
        return Dates.today();
    }

    function shiftDate(iso, days) {
        return Dates.shiftDate(iso, days);
    }

    function parseDate(iso) {
        return Dates.parseDate(iso);
    }

    function typedDate(text) {
        return Dates.typedDate(text);
    }

    // Would this edit be refused now? For the controls' disabled state.
    function blocksLess(next) {
        return Focus.locked && Rules.narrows(config, next);
    }

    function timeBlocksLess(key, hm) {
        return blocksLess(Rules.withTime(config, key, hm));
    }

    FileView {
        id: file

        path: Focus.dir + "/config.json"
        watchChanges: true
        printErrors: false
        atomicWrites: true
        onFileChanged: reload()
        onLoaded: {
            let c = null;
            try {
                c = JSON.parse(text());
            } catch (e) {}
            root.config = Rules.sane(c);
        }
    }
}
