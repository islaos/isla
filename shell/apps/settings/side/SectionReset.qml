// Puts one section's settings back to their defaults and remembers what they were, so a toast can offer Undo.
import QtQuick
import qs.services.games
import qs.services.power
import qs.services.state

// Island, Games and Lock and idle own a set of settings (the Storybook's
// menus.js `resets`). snapshot(id) copies the current values, reset(id)
// writes the defaults and restore(id, values) writes a snapshot back.
QtObject {
    id: reset

    // The defaults are IslaSettings' own: a fresh adapter holds them.
    readonly property IslaSettings fresh: IslaSettings {}
    readonly property var islandKeys: ["hover", "pinned", "expandWith", "workspaces", "wsNumber", "idleDelay", "trackPeek", "showPlaying", "spotifyEnabled", "sync", "glancePill", "reducedMotion", "demoHidesMusic", "uiScale", "textScale", "noticeScale"]
    readonly property var island: islandKeys.reduce((o, k) => Object.assign(o, {
            [k]: fresh[k]
        }), {})
    readonly property var idle: ({
            lockAfter: IdleSettings.defaultLockAfter,
            monitorsOffAfter: IdleSettings.defaultMonitorsOffAfter,
            lockBeforeSleep: true,
            appsKeepAwake: true
        })

    function can(id) {
        return id === "island" || id === "games" || id === "lockidle";
    }

    function snapshot(id) {
        if (id === "island")
            return islandKeys.reduce((o, k) => Object.assign(o, {
                    [k]: IslaState[k]
                }), {});
        if (id === "lockidle")
            return Object.keys(idle).reduce((o, k) => Object.assign(o, {
                    [k]: IdleSettings[k]
                }), {});
        return JSON.parse(JSON.stringify(Games.settings));
    }

    function reset(id) {
        if (id === "games") {
            restore(id, Object.assign({}, Games.defaults, {
                exceptions: Games.settings.exceptions
            }));
        } else {
            restore(id, id === "island" ? island : idle);
        }
    }

    function restore(id, values) {
        if (id === "games")
            Games.set(values);
        else
            Object.keys(values).forEach(k => id === "island" ? IslaState.setIslandPref(k, values[k]) : IdleSettings.set(k, values[k]));
    }
}
