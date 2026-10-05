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

    readonly property ThemeColors colors: ThemeColors {}

    readonly property color pill: "#000000"
    readonly property bool dark: colors.mode !== "light"
    readonly property color ink: dark ? colors.on_surface : colors.surface
    readonly property color inkDim: Qt.alpha(ink, 0.6)
    readonly property color inkFaint: Qt.alpha(ink, 0.34)
    // Neutral fills drawn on the black pill (buttons, inset containers).
    readonly property color fill: Qt.alpha(ink, 0.09)
    readonly property color fillHover: Qt.alpha(ink, 0.15)
    readonly property color accent: legible(colors.primary)
    readonly property color onAccent: luminance(accent) > 0.42 ? "#000000" : "#ffffff"
    readonly property color danger: legible(colors.error)

    readonly property string font: "TeX Gyre Heros"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"

    // Material Design glyphs shipped in every Nerd Font.
    readonly property Glyphs glyph: Glyphs {}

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

        adapter: root.colors
    }
}
