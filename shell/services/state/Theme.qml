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
    readonly property color fillPress: Qt.alpha(ink, 0.2)
    readonly property color accent: legible(colors.primary)
    // Keyboard selection, a remote device, badges.
    readonly property color accentTint: Qt.alpha(accent, 0.18)
    // Text on the accent: the palette's own on_primary when it holds 4.5:1
    // on the (possibly lightened) accent, else black or white, whichever
    // contrasts more. They tie at luminance 0.179 and legible() lifts the
    // accent to 0.18 or more, so in practice the fallback is black. Not
    // named onAccent: QML reads a property named "on" plus a capital as a
    // signal handler, and its binding never applied (it stayed black).
    readonly property color inkOnAccent: contrast(colors.on_primary, accent) >= 4.5 ? colors.on_primary : (luminance(accent) > 0.179 ? "#000000" : "#ffffff")
    readonly property color danger: legible(colors.error)
    readonly property color dangerTint: Qt.alpha(danger, 0.16)
    // Raised surfaces on the black pill: tooltips, the lyrics follow chip.
    readonly property color tip: "#1d1f26"
    readonly property color raised: "#0e0f12"

    // Reduced motion: springs snap, Reveal becomes a short crossfade, lyric
    // lines swap without rolling, equalizers freeze, skeletons stop
    // sweeping. ISLA_REDUCED_MOTION=1 or the island setting turns it on;
    // tools may flip it.
    property bool reducedMotion: Quickshell.env("ISLA_REDUCED_MOTION") === "1" || IslaState.reducedMotion

    readonly property string font: "TeX Gyre Heros"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"

    // Sizes (IslaState: uiScale, textScale, noticeScale). `ui` scales the
    // whole island: IslaWindow draws every view under one transform, so the
    // views keep their 100% pixels and the pill keeps its shape. `text`
    // multiplies the type on top of it (fs, pt), `notice` the
    // notifications' metrics (glance row, banner, ear).
    readonly property real ui: bounded(IslaState.uiScale, 0.75, 2)
    readonly property real text: bounded(IslaState.textScale, 0.8, 1.6)
    readonly property real notice: bounded(IslaState.noticeScale, 1, 1.5)
    // Native glyphs are rasterized at their unscaled size, so under the
    // island's transform they would blur; curves stay sharp at any scale
    // (distance fields fringe in colour on the black pill).
    readonly property int textRendering: ui === 1 ? Text.NativeRendering : Text.CurveRendering

    // A font's pixel size at the text size (pixelSize takes whole pixels).
    function fs(px) {
        return Math.max(1, Math.round(px * text));
    }

    // A font's point size at the text size, for the half pixel sizes
    // (points at 96 dpi).
    function pt(px) {
        return px * text * 0.75;
    }

    function bounded(value, low, high) {
        return Math.max(low, Math.min(high, Number(value) || 1));
    }

    // Material Design glyphs shipped in every Nerd Font.
    readonly property Glyphs glyph: Glyphs {}

    function luminance(c) {
        const lin = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    // WCAG contrast ratio between two colors (strings or colors), 1 to 21.
    function contrast(a, b) {
        const la = luminance(Qt.color(a));
        const lb = luminance(Qt.color(b));
        return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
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
