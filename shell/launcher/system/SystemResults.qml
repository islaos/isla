// The launcher's system results: Control center pages, its quick toggles with their switch, Island settings, the screen tools (Capture, Pick a color, Text from a region, Annotate the screen), the Scratchpad, the screen recorder and the session actions, ranked against the query.
import QtQuick
import qs.control
import qs.glances.notes
import qs.services.annotate
import qs.services.capture
import qs.services.desktop
import qs.services.island
import qs.services.recorder
import qs.services.state
import qs.services.tools
import qs.services.power

// Created with the open launcher only (its Loader), so the toggles'
// bindings to Wi-Fi, Bluetooth and the VPN exist only while it is on
// screen. A result is { system: def, name, score }; a def has its title,
// line, glyph, the words it also answers to, and either `tile` (a quick
// toggle: its switch flips in place) or `act(screen)`.
QtObject {
    id: results

    readonly property ControlTiles tiles: ControlTiles {}

    readonly property var pages: [
        page("Control center", "Quick toggles, sound and network", Theme.glyph.tune, "settings quick toggles super+c", "front"),
        page("Sound", "Output, input and app volumes", Theme.glyph.volumeHigh, "audio volume speakers microphone output input", "sound"),
        page("Network", "Wi-Fi and wired", Theme.glyph.wifi, "internet ethernet wired wifi connection", "network"),
        page("Bluetooth", "Devices and pairing", Theme.glyph.bluetooth, "devices pair headphones mouse keyboard", "bluetooth"),
        page("Power", "Power mode, Keep awake and session", Theme.glyph.power, "power mode performance balanced saver keep awake", "power"),
        page("Display", "Brightness, night light and monitors", Theme.glyph.brightness, "brightness screen monitors night light warmth", "display"),
        page("Wallhaven", "Search and download wallpapers", Theme.glyph.imageSearch, "wallpaper wallpapers background browse download", "wallhaven"),
        page("Steam Workshop", "Wallpaper Engine videos to get in Steam", Theme.glyph.steam, "wallpaper engine workshop steam video live animated", "workshop"),
        {
            title: "Island settings",
            sub: "Appearance, size and glances",
            glyph: Theme.glyph.island,
            words: "preferences appearance theme size glances",
            act: screen => SettingsApp.open(screen, "island")
        }
    ]
    // The screen tools close the launcher and start once it has left the
    // screen (ToolRun), so the frozen screen they show never has it.
    readonly property var tools: [
        {
            title: "Capture",
            sub: "Screenshot, record, or a screen tool (Print)",
            glyph: Theme.glyph.capture,
            words: "capture screenshot screen shot snip print record recording grab",
            act: screen => Capture.open(screen, "screenshot")
        },
        {
            title: "Pick a color",
            sub: "Copies its hex, also rgb and hsl (Super+Shift+C)",
            glyph: Theme.glyph.eyedropper,
            words: "color colour picker eyedropper pipette hex rgb hsl",
            act: () => ScreenColor.pick()
        },
        {
            title: "Text from a region",
            sub: "Copies the text it reads (Super+Shift+X)",
            glyph: Theme.glyph.textRecognition,
            words: "ocr text recognition read extract copy scan",
            act: () => ScreenText.grab()
        },
        {
            title: "Annotate the screen",
            sub: "Draw over the frozen screen, then copy (Super+Shift+D)",
            glyph: Theme.glyph.pen,
            words: "annotate draw pen highlighter screenshot markup",
            act: screen => Annotate.open(screen, "")
        }
    ]
    // Lock locks at once, as the Power page's Lock does; Restart and Shut
    // down ask first through the Power page's countdown card (Session).
    readonly property var session: [
        {
            title: "Lock",
            sub: "Locks the screen",
            glyph: Theme.glyph.lock,
            words: "lock screen",
            act: () => {
                IslaState.closeLauncher();
                Session.lock();
            }
        },
        action("Restart", Theme.glyph.restart, "reboot", "reboot"),
        action("Shut down", Theme.glyph.power, "power off shutdown poweroff", "poweroff")
    ]
    // The Scratchpad opens its card; the recorder's results start a
    // recording (after the launcher has left the screen, Recorder), or
    // are one Stop recording while one runs: per kind, one with the
    // remembered audio (the keys'), then one per other audio, which the
    // keys then keep.
    readonly property var notes: [
        {
            title: "Scratchpad",
            sub: "Your note (Super+N)",
            glyph: Theme.glyph.noteText,
            words: "notes note scratchpad jot write text",
            act: screen => NotesActions.open(Decks.deck(screen))
        }
    ]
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
    ] : records("monitor", "Record the screen", "The focused monitor", "Super+Alt+R").concat(records("region", "Record a region", "Drag a region or click a window", "Super+Shift+R"))
    // The glyph and line stay on the tile (the row reads them), so a flip
    // never rebuilds the results under the selection. Only the on and off
    // tiles (Night light, Wi-Fi, ...): Power mode steps through three
    // modes, which a switch would misstate, so it is the Power page's.
    readonly property var toggles: tiles.shown.filter(t => t.key !== "power").map(t => ({
                title: t.title,
                words: "toggle switch " + t.key,
                tile: t
            }))

    function page(title, sub, glyph, words, name) {
        return {
            title: title,
            sub: sub,
            glyph: glyph,
            words: words,
            act: screen => ControlCenter.open(Decks.deck(screen), name)
        };
    }

    // The countdown card shows over the island the launcher was on.
    function action(title, glyph, words, name) {
        return {
            title: title,
            sub: "Asks first, 10 s countdown",
            glyph: glyph,
            words: words,
            act: screen => {
                IslaState.closeLauncher();
                Session.ask(name, screen);
            }
        };
    }

    function records(kind, title, place, key) {
        const kept = Recorder.audio;
        const others = Recorder.audios.filter(a => a !== kept).map(a => record(title + audioTitles[a], place + "; the record keys keep this audio", kind, a, () => Recorder.choose(kind, a)));
        return [record(title, place + Recorder.audioWords[kept] + " (" + key + ")", kind, kept, () => Recorder.start(kind, "last"))].concat(others);
    }

    function record(title, sub, kind, audio, act) {
        return {
            title: title,
            sub: sub,
            glyph: Theme.glyph.recordCircle,
            words: "record recording screen video capture screencast" + audioWords[audio] + (kind === "region" ? " region area window" : " monitor"),
            act: act
        };
    }

    // The title ranks like an app's name (AppIndex.rank); the extra words
    // only when one starts with the query ("audio" finds Sound, "wi" does
    // not find every "switch"). A step behind an app of the same name:
    // what the user named is more often the app.
    function search(query) {
        const q = query.trim().toLowerCase();
        if (q === "")
            return [];
        const found = [];
        for (const def of pages.concat(toggles, tools, notes, recorder, session)) {
            const word = def.words.split(" ").some(w => w.startsWith(q)) ? 440 : 0;
            const score = Math.max(AppIndex.rank(def.title, q), word);
            if (score > 0)
                found.push({
                    system: def,
                    name: def.title,
                    score: score - 5
                });
        }
        return found;
    }
}
