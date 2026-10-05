pragma Singleton

// Palette, fonts, sizes and glyphs shared by every island view.

import QtQuick
import Quickshell
import Quickshell.Io

// Palette, type and glyphs shared by every island view.
//
// The pill is always black, like Apple's island, so it reads as part of the
// bezel. The palette file only feeds what sits on top of it: text and the
// accent. Text on black must stay light in both modes, so in light mode the
// palette's light `surface` plays the ink role instead of `on_surface`.
Singleton {
    id: root

    readonly property string colorsPath: {
        const explicit = Quickshell.env("ISLA_COLORS");
        if (explicit)
            return explicit;
        const config = Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config");
        return config + "/isla/colors.json";
    }

    readonly property color pill: "#000000"
    readonly property bool dark: adapter.mode !== "light"
    readonly property color ink: dark ? adapter.on_surface : adapter.surface
    readonly property color inkDim: Qt.alpha(ink, 0.6)
    readonly property color inkFaint: Qt.alpha(ink, 0.34)
    // Neutral fills drawn on the black pill (buttons, inset containers).
    readonly property color fill: Qt.alpha(ink, 0.09)
    readonly property color fillHover: Qt.alpha(ink, 0.15)
    readonly property color accent: legible(adapter.primary)
    readonly property color onAccent: luminance(accent) > 0.42 ? "#000000" : "#ffffff"
    readonly property color danger: legible(adapter.error)

    readonly property string font: "TeX Gyre Heros"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"

    // Material Design glyphs shipped in every Nerd Font.
    readonly property QtObject glyph: QtObject {
        readonly property string wifi: String.fromCodePoint(0xF05A9)
        readonly property string wifiOff: String.fromCodePoint(0xF05AA)
        readonly property string ethernet: String.fromCodePoint(0xF0200)
        readonly property string volumeHigh: String.fromCodePoint(0xF057E)
        readonly property string volumeMedium: String.fromCodePoint(0xF0580)
        readonly property string volumeLow: String.fromCodePoint(0xF057F)
        readonly property string volumeOff: String.fromCodePoint(0xF0581)
        readonly property string bluetooth: String.fromCodePoint(0xF00AF)
        readonly property string bluetoothConnected: String.fromCodePoint(0xF00B1)
        readonly property string bluetoothOff: String.fromCodePoint(0xF00B2)
        readonly property string search: String.fromCodePoint(0xF0349)
        readonly property string settings: String.fromCodePoint(0xF0493)
        readonly property string power: String.fromCodePoint(0xF0425)
        readonly property string enter: String.fromCodePoint(0xF0311)
        readonly property string tray: String.fromCodePoint(0xF01D8)
        readonly property string play: String.fromCodePoint(0xF040A)
        readonly property string pause: String.fromCodePoint(0xF03E4)
        readonly property string next: String.fromCodePoint(0xF04AD)
        readonly property string previous: String.fromCodePoint(0xF04AE)
        readonly property string music: String.fromCodePoint(0xF0387)
        readonly property string bell: String.fromCodePoint(0xF009A)
        readonly property string bellOff: String.fromCodePoint(0xF009B)
        readonly property string close: String.fromCodePoint(0xF0156)
        readonly property string clearAll: String.fromCodePoint(0xF039F)
        readonly property string whatsapp: String.fromCodePoint(0xF05A3)
        readonly property string slack: String.fromCodePoint(0xF04B1)
        readonly property string spotify: String.fromCodePoint(0xF04C7)

        // Weather, keyed by Open-Meteo's WMO groups in Weather.qml.
        readonly property string sunny: String.fromCodePoint(0xF0599)
        readonly property string night: String.fromCodePoint(0xF0594)
        readonly property string partlyCloudy: String.fromCodePoint(0xF0595)
        readonly property string nightPartlyCloudy: String.fromCodePoint(0xF0F31)
        readonly property string cloudy: String.fromCodePoint(0xF0590)
        readonly property string fog: String.fromCodePoint(0xF0591)
        readonly property string rainy: String.fromCodePoint(0xF0597)
        readonly property string pouring: String.fromCodePoint(0xF0596)
        readonly property string snowy: String.fromCodePoint(0xF0598)
        readonly property string snowyRainy: String.fromCodePoint(0xF067F)
        readonly property string lightning: String.fromCodePoint(0xF0593)
        readonly property string lightningRainy: String.fromCodePoint(0xF067E)
    }

    function luminance(c) {
        const lin = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    // Lightens a palette color until it holds at least 4.5:1 against black.
    function legible(value) {
        let c = Qt.color(value);
        for (let i = 0; i < 12 && luminance(c) < 0.18; i++)
            c = Qt.hsla(c.hslHue, c.hslSaturation, Math.min(1, c.hslLightness + 0.06), 1);
        return c;
    }

    FileView {
        path: root.colorsPath
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: adapter

            property string mode: "dark"
            property string primary: "#3584e4"
            property string on_primary: "#ffffff"
            property string secondary: "#1b467c"
            property string tertiary: "#ffffff"
            property string surface: "#242424"
            property string surface_container: "#1e1e1e"
            property string surface_container_high: "#282828"
            property string on_surface: "#ffffff"
            property string on_surface_variant: "#ffffff"
            property string outline: "#706b7a"
            property string error: "#c01c28"
        }
    }
}
