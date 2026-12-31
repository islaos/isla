// Game mode's undo record: the Hyprland options it turns off, saved in state.json (`gameRestore`) before they are zeroed, put back on off or after a restart, and kept in step with a config reload while on.
import QtQuick
import Quickshell
import qs.services.core
import qs.services.state
import ".."

Scope {
    id: root

    // The GameMode singleton (its `on` and `instance`).
    required property var game

    // The options Game mode turns off.
    readonly property var options: ["animations:enabled", "decoration:blur:enabled"]

    Hyprctl {
        id: hyprctl
    }

    function zero() {
        hyprctl.set(options, options.map(() => 0));
    }

    // The options as they were (null where unreadable) for `done`, now
    // zeroed. Off in the meantime: Game mode's first read goes straight
    // back (`undo`: the disable found no record to restore); a reload's
    // does not, since the disable's own restore is queued after it.
    function capture(done, undo) {
        hyprctl.swap(options, values => {
            if (root.game.on)
                done(values);
            else if (undo)
                hyprctl.set(root.options, values);
        });
    }

    // Game mode goes on: the undo record, Do not disturb and the Performance
    // hold (its cookie goes to `held`, -1 when refused).
    function engage(values, dnd, held) {
        save(values, dnd);
        IslaState.setIslandPref("dnd", true);
        IslaSystem.request("hold", {
            profile: "performance",
            reason: "Game mode" // i18n: not text
        }, (ok, result, message) => {
            if (!ok)
                console.warn("game mode: no Performance hold:", result, message); // i18n: not text
            held(ok ? result.cookie : -1);
        });
    }

    function save(values, dnd) {
        IslaState.setIslandPref("gameRestore", {
            dnd: dnd,
            instance: game.instance,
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

    // Puts back what `saved` holds, and forgets it once Hyprland took the
    // values. Its values come back from state.json as a list Array.isArray
    // does not take. Another Hyprland session's values are dropped.
    function restore(saved) {
        IslaState.setIslandPref("dnd", saved.dnd === true);
        const values = Array.from(saved.values ?? []);
        if (saved.instance !== game.instance || values.length !== options.length) {
            IslaState.setIslandPref("gameRestore", null);
            return;
        }
        hyprctl.set(options, values, ok => {
            if (!ok)
                // i18n: not text
                console.warn("game mode: hyprctl could not restore the options; kept for the next start");
            else if (!root.game.on)
                IslaState.setIslandPref("gameRestore", null);
        });
    }

    // Hyprland reloaded its config while on: the config's values are the
    // ones to put back now (merged with the saved ones, see merge), and
    // they go to 0 again in the same call.
    function reloaded() {
        if (!game.on)
            return;
        capture(values => {
            const saved = IslaState.gameRestore;
            if (!saved)
                return;
            root.save(root.merge(Array.from(saved.values ?? []), values), saved.dnd === true);
        });
    }
}
