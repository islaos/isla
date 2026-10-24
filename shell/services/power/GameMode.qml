pragma Singleton

// Game mode: Do not disturb, the minimal pill, Hyprland's animations and blur off and a Performance hold, all put back exactly on off or after a restart; on by itself while GameMode runs a game.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.core
import qs.services.state
import "power.js" as Words

// What it changes is saved first (state.json's `gameRestore`: Do not
// disturb, the Hyprland options as they were, and the Hyprland instance
// they belong to), so off, or the next start after a crash or a restart,
// puts back exactly that. The record goes only once hyprctl wrote the
// values back (exit 0); a start in another Hyprland session puts back Do
// not disturb only, since its options come from its own config. A config
// reload while on (Hyprland's `configreloaded`) brings the config's
// values back: they are saved as the new ones to restore, and turned off
// again. Performance is a power-profiles-daemon hold from isla-system
// ("Isla", "Game mode"): ppd drops it with the helper, and a mode picked
// by hand ends it. The pill reads IslaState.gameMode (minimal, no media
// slots, the gamepad mark). GameMode's clients (isla-system's `gamemode`
// event) turn it on; the last one leaving turns it off if they did.
// Turned off by hand while a game runs, it stays off until no game runs.
Singleton {
    id: root

    readonly property bool on: IslaState.gameMode
    property bool auto: false
    property bool declined: false
    property var clients: []
    readonly property string clientName: clients.length > 0 ? Words.gameName(clients[0].exe) : ""
    property int cookie: -1
    property bool started: false
    // state.json loads after the shell starts: nothing is restored or
    // turned on before what a previous run saved is known.
    readonly property bool ready: started && IslaState.file.settled
    readonly property string instance: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""

    // The options Game mode turns off.
    readonly property var options: ["animations:enabled", "decoration:blur:enabled"]

    function start() {
        IslaSystem.start();
        started = true;
    }

    // Later: written inside the load, the adapter would take the file's
    // values back over the restore.
    onReadyChanged: if (ready)
        Qt.callLater(() => {
            const saved = IslaState.gameRestore;
            if (saved)
                root.restore(saved);
            root.follow(root.clients);
        })

    function toggle() {
        if (on) {
            declined = clients.length > 0;
            disable();
        } else {
            enable(false);
        }
    }

    // Reads and zeroes the options in one hyprctl call, so nothing (a
    // config reload) can land between them. A record a failed restore left
    // behind keeps its values: they are still the ones from before Game
    // mode.
    function enable(byGame) {
        if (on)
            return;
        auto = byGame;
        IslaState.gameMode = true;
        const saved = IslaState.gameRestore;
        if (saved && saved.instance === instance) {
            hyprctl.set(options, options.map(() => 0));
            apply(Array.from(saved.values ?? []), saved.dnd === true);
        } else {
            capture(values => root.apply(values, IslaState.dnd), true);
        }
    }

    // The options as they were (null where unreadable) for `done`, now
    // zeroed. Off in the meantime: Game mode's first read goes straight
    // back (`undo`: the disable found no record to restore); a reload's
    // does not, since the disable's own restore is queued after it.
    function capture(done, undo) {
        hyprctl.swap(options, values => {
            if (root.on)
                done(values);
            else if (undo)
                hyprctl.set(root.options, values);
        });
    }

    function apply(values, dnd) {
        save(values, dnd);
        IslaState.setIslandPref("dnd", true);
        IslaSystem.request("hold", {
            profile: "performance",
            reason: "Game mode"
        }, (ok, result, message) => {
            if (!ok)
                console.warn("game mode: no Performance hold:", result, message);
            root.held(ok ? result.cookie : -1);
        });
    }

    function save(values, dnd) {
        IslaState.setIslandPref("gameRestore", {
            dnd: dnd,
            instance: instance,
            values: values
        });
    }

    // The values to keep after a reload: what the config says now, except
    // that a 0 (or nothing) never replaces a saved value other than 0. A 0
    // read back is Game mode's own write (a second reload, or one that
    // came before the config was read), not the user's choice.
    function merge(saved, read) {
        return read.map((v, i) => (v === null || v === 0) && saved[i] !== null && saved[i] !== undefined && saved[i] !== 0 ? saved[i] : v);
    }

    // A hold back after Game mode went off, or a second one, goes at once.
    function held(c) {
        if (c < 0)
            return;
        if (!on || cookie >= 0)
            release(c);
        else
            cookie = c;
    }

    function release(c) {
        IslaSystem.request("release", {
            cookie: c
        }, null);
    }

    function disable() {
        if (!on)
            return;
        if (cookie >= 0)
            release(cookie);
        cookie = -1;
        auto = false;
        const saved = IslaState.gameRestore;
        if (saved)
            restore(saved);
        IslaState.gameMode = false;
    }

    // Puts back what `saved` holds, and forgets it once Hyprland took the
    // values. Its values come back from state.json as a list Array.isArray
    // does not take. Another Hyprland session's values are dropped.
    function restore(saved) {
        IslaState.setIslandPref("dnd", saved.dnd === true);
        const values = Array.from(saved.values ?? []);
        if (saved.instance !== instance || values.length !== options.length) {
            IslaState.setIslandPref("gameRestore", null);
            return;
        }
        hyprctl.set(options, values, ok => {
            if (!ok)
                console.warn("game mode: hyprctl could not restore the options; kept for the next start");
            else if (!root.on)
                IslaState.setIslandPref("gameRestore", null);
        });
    }

    // Hyprland reloaded its config while on: the config's values are the
    // ones to put back now (merged with the saved ones, see merge), and
    // they go to 0 again in the same call.
    function reloaded() {
        if (!on)
            return;
        capture(values => {
            const saved = IslaState.gameRestore;
            if (!saved)
                return;
            root.save(root.merge(Array.from(saved.values ?? []), values), saved.dnd === true);
        });
    }

    function follow(list) {
        clients = list;
        if (!ready)
            return;
        if (list.length === 0) {
            declined = false;
            if (on && auto)
                disable();
        } else if (!on && !declined) {
            enable(true);
        }
    }

    Hyprctl {
        id: hyprctl
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.reloaded();
        }
    }

    Connections {
        target: IslaSystem

        function onEvent(m) {
            if (m.event === "gamemode")
                root.follow(m.clients ?? []);
            else if (m.event === "released" && m.cookie === root.cookie)
                root.cookie = -1;
        }

        function onStopped() {
            root.cookie = -1;
        }
    }
}
