// The launcher's system results: every feature of Isla's registry (services/guide/features.js) the launcher does not list some other way, the Control center's quick toggles with their switch, and the screen recorder's live results, ranked against the query.
import QtQuick
import qs.control
import qs.services.desktop
import qs.services.guide
import qs.services.plugins.registry
import qs.services.recorder
import qs.services.state
import "../../services/guide/features.js" as Registry

// Created with the open launcher only (its Loader), so the toggles'
// bindings to Wi-Fi, Bluetooth and the VPN exist only while it is on
// screen. A result is { system: def, name, score }; a def has its title,
// line, glyph, the words it also answers to, and either `tile` (a quick
// toggle: its switch flips in place) or `act(screen)`. A feature runs
// through FeatureActions, as the Features map's rows do; one with a tile
// shown here is that tile's switch, and the apps, the recorder and the
// launcher itself are results of their own (`launcher: false`).
QtObject {
    id: results

    readonly property ControlTiles tiles: ControlTiles {}
    readonly property var tileKeys: tiles.shown.map(t => t.key)

    readonly property var features: Registry.all().filter(e => e.opens !== false && e.launcher !== false && !(e.tile && tileKeys.includes(e.tile))).map(e => ({
                title: e.name,
                sub: results.line(e),
                glyph: Theme.glyph[e.glyph] ?? "",
                words: e.words,
                act: screen => FeatureActions.run(e.id, screen, "launcher")
            }))
    // An audio choice in a result's title, and the words it answers to.
    readonly property var audioTitles: ({
            none: " without sound",
            mic: " with the microphone",
            system: " with system audio",
            both: " with system audio and the microphone"
        })
    readonly property var audioWords: ({
            none: " silent mute",
            mic: " microphone mic voice sound",
            system: " system audio sound desktop speakers",
            both: " system audio sound desktop speakers microphone mic voice"
        })
    // One Stop recording while one runs; else per kind, one with the
    // remembered audio (the keys'), then one per other audio, which the
    // keys then keep. Their names and lines are the registry's.
    readonly property var recorder: Recorder.recording ? [
        {
            title: "Stop recording",
            sub: "Saves it to Videos/Isla",
            glyph: Theme.glyph.stop,
            words: "record recording screen video capture stop save",
            act: () => {
                IslaState.closeLauncher();
                Recorder.stop();
            }
        }
    ] : records("record-monitor", "monitor").concat(records("record-region", "region"))
    // The glyph and line stay on the tile (the row reads them), so a flip
    // never rebuilds the results under the selection. Only the on and off
    // tiles (Night light, Wi-Fi, ...): Power mode steps through three
    // modes, which a switch would misstate, so it is the Power page's.
    readonly property var toggles: tiles.shown.filter(t => t.key !== "power").map(t => ({
                title: t.title,
                words: "toggle switch " + t.key,
                tile: t
            }))

    // A feature's line, with its keys: "Copies the text it reads
    // (Super+Shift+X)".
    function line(e) {
        const keys = Registry.keyText(e);
        return keys !== "" ? e.line + " (" + keys + ")" : e.line;
    }

    function records(id, kind) {
        const e = Registry.byId(id);
        const kept = Recorder.audio;
        const others = Recorder.audios.filter(a => a !== kept).map(a => record(e, e.name + audioTitles[a], e.line + "; the record keys keep this audio", a, () => Recorder.choose(kind, a)));
        return [record(e, e.name, e.line + Recorder.audioWords[kept] + " (" + Registry.keyText(e) + ")", kept, () => Recorder.start(kind, "last"))].concat(others);
    }

    function record(e, title, sub, audio, act) {
        return {
            title: title,
            sub: sub,
            glyph: Theme.glyph[e.glyph],
            words: e.words + audioWords[audio],
            act: act
        };
    }

    // The title ranks like an app's name (AppIndex.rank); the extra words
    // only when the query starts one of them, phrases too ("audio" finds
    // Sound, "record the screen" the monitor's recording, "wi" does not
    // find every "switch"). A step behind an app of the same name: what
    // the user named is more often the app.
    function search(query) {
        const q = query.trim().toLowerCase();
        if (q === "")
            return [];
        const found = [];
        for (const def of features.concat(toggles, recorder)) {
            const word = (" " + def.words).includes(" " + q) ? 440 : 0;
            const score = Math.max(AppIndex.rank(def.title, q), word);
            if (score > 0)
                found.push({
                    system: def,
                    name: def.title,
                    score: score - 5
                });
        }
        // The plugins' sources are ranked with the rest.
        return found.concat(PluginRegistry.search(query, () => IslaState.closeLauncher()));
    }
}
