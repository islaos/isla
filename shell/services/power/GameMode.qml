pragma Singleton

// Game mode: Do not disturb, the minimal pill, Hyprland's animations and blur off and a Performance hold, all put back exactly on off or after a restart; on by itself while GameMode runs a game.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services.core
import qs.services.state
import "parts"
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
    readonly property string instance: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? "" // i18n: not text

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
                store.restore(saved);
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
            store.zero();
            store.engage(Array.from(saved.values ?? []), saved.dnd === true, root.held);
        } else {
            store.capture(values => store.engage(values, IslaState.dnd, root.held), true);
        }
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
            store.restore(saved);
        IslaState.gameMode = false;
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

    GameRestore {
        id: store

        game: root
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name === "configreloaded")
                store.reloaded();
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
