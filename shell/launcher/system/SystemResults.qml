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

    readonly property var features: Registry.all(IslaState.featureView).filter(e => e.opens !== false && e.launcher !== false && !(e.tile && tileKeys.includes(e.tile))).map(e => ({
                title: Registry.text(e.name),
                english: e.name,
                sub: results.line(e),
                glyph: Theme.glyph[e.glyph] ?? "",
                words: e.words + " " + Registry.text(e.words),
                act: screen => FeatureActions.run(e.id, screen, "launcher")
            }))
    readonly property RecorderResults recorder: RecorderResults {}
    // The toggles' English titles, by tile key.
    readonly property var tileNames: ({
            // i18n: not text
            wifi: "Wi-Fi",
            // i18n: not text
            bluetooth: "Bluetooth",
            // i18n: not text
            dnd: "Do not disturb",
            // i18n: not text
            night: "Night light",
            // i18n: not text
            awake: "Keep awake",
            // i18n: not text
            vpn: "VPN",
            // i18n: not text
            dark: "Dark mode",
            // i18n: not text
            game: "Game mode"
        })
    // The glyph and line stay on the tile (the row reads them), so a flip
    // never rebuilds the results under the selection. Only the on and off
    // tiles (Night light, Wi-Fi, ...): Power mode steps through three
    // modes, which a switch would misstate, so it is the Power page's.
    readonly property var toggles: tiles.shown.filter(t => t.key !== "power").map(t => ({
                title: t.title,
                english: results.tileNames[t.key],
                //: Search words of a quick toggle.
                // i18n: not text
                words: "toggle switch " + qsTrId("launcher.systemResults.toggleSwitch") + " " + t.key,
                tile: t
            }))

    // A feature's line, with its keys: "Copies the text it reads
    // (Super+Shift+X)".
    function line(e) {
        const keys = Registry.keyText(e);
        const text = Registry.text(e.line);
        return keys !== "" ? text + " (" + keys + ")" : text;
    }

    // A def's score: its title in either language, else its words.
    function rank(def, q) {
        const title = Math.max(AppIndex.rank(def.title, q), AppIndex.rank(def.english, q));
        const word = Registry.fold(" " + def.words).includes(" " + q);
        return Math.max(title, word ? 440 : 0);
    }

    // The title ranks like an app's name (AppIndex.rank); the extra words
    // only when the query starts one of them, phrases too ("audio" finds
    // Sound, "record the screen" the monitor's recording, "wi" does not
    // find every "switch"). A step behind an app of the same name: what
    // the user named is more often the app.
    function search(query) {
        const q = Registry.fold(query.trim());
        if (q === "")
            return [];
        const found = [];
        for (const def of features.concat(toggles, recorder.defs)) {
            const score = rank(def, q);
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
