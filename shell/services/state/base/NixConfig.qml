pragma Singleton

// What the Nix configuration chose (modules.isla.apps, keybinds and settings), read once from ISLA_NIX_CONFIG.

import Quickshell
import Quickshell.Io

// A change to the options restarts the island with a new file, so nothing
// here changes while it runs.
Singleton {
    id: root

    readonly property var data: parse(file.text())
    // Apps turned off by Nix, by name.
    readonly property var appsOff: data.appsOff ?? []
    // Web apps Nix keeps in their own look, by name.
    readonly property var appsOriginal: data.appsOriginal ?? []
    // Features' keys to replace: {"SUPER, S": ["SUPER, P"]} (features.js).
    readonly property var keys: data.keys ?? ({})
    // state.json keys Nix sets.
    readonly property var settings: data.settings ?? ({})

    function parse(text) {
        try {
            return JSON.parse(text || "{}");
        } catch (e) {
            console.warn("isla: ISLA_NIX_CONFIG is not JSON:", e); // i18n: not text
            return {};
        }
    }

    readonly property FileView file: FileView {
        id: file

        path: Quickshell.env("ISLA_NIX_CONFIG") || "" // i18n: not text
        blockLoading: true
        printErrors: false
    }
}
