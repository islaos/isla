pragma Singleton

// The active theme's color tokens (crossfaded on a switch), fonts, sizes and glyphs shared by every island view.

import QtQuick
import Quickshell
import "../theme/color.js" as Color
import qs.services.theme

// The theme decides every color: the island's body at rest (`rest`) and
// open (`sheet`), the surface ladder above it, the text levels, the accent
// and the status colors. ThemeRegistry resolves the active theme (built-in
// or a user file, docs/themes.md) to tokens; here they become properties
// that crossfade over 360 ms when the theme or the mode changes. Views
// read only these, never literal colors.
Singleton {
    id: root

    // Automatic follows colors.json's mode (Noctalia's Super+Shift+T), or
    // the desktop's color-scheme without that file; Light and Dark force it.
    readonly property bool dark: {
        if (IslaState.appearance === "light")
            return false;
        if (IslaState.appearance === "dark")
            return true;
        return ThemeRegistry.paletteLoaded ? ThemeRegistry.palette.mode !== "light" : SystemScheme.dark;
    }
    // The active theme: {id, name, variant, tokens}, tokens as Qt color
    // strings (the crossfade's target; PagePalette reads them as is).
    readonly property var active: ThemeRegistry.resolve(dark ? IslaState.darkTheme : IslaState.lightTheme, dark ? "dark" : "light")
    readonly property var tokens: active.tokens

    // The island's body: at rest, and while a view is open on it.
    readonly property color rest: lerp("rest")
    readonly property color sheet: lerp("sheet")
    // Surfaces above the sheet: cards, sidebars and inset groups; a card
    // on a card; menus, popovers and modals; a row under the pointer; the
    // selected row (text on it moves up one level); fields.
    readonly property color raised: lerp("raised")
    readonly property color raisedHigh: lerp("raisedHigh")
    readonly property color overlay: lerp("overlay")
    readonly property color hover: lerp("hover")
    readonly property color selected: lerp("selected")
    readonly property color input: lerp("input")
    // Text: primary, secondary, tertiary, disabled. All but disabled hold
    // WCAG AA on every surface above.
    readonly property color ink: lerp("ink")
    readonly property color inkDim: lerp("inkDim")
    readonly property color inkFaint: lerp("inkFaint")
    readonly property color inkDisabled: lerp("inkDisabled")
    // Hairlines between areas; 1 px boundaries of fields and controls
    // (3:1); translucent ink fills for buttons and wells, at rest, hovered
    // and pressed, over any surface.
    readonly property color line: lerp("line")
    readonly property color border: lerp("border")
    readonly property color fill: lerp("fill")
    readonly property color fillHover: lerp("fillHover")
    readonly property color fillPress: lerp("fillPress")
    // The accent, legible as text on every surface and a fill under
    // inkOnAccent; its tints for keyboard selection, remote devices,
    // badges. Not named onAccent: QML reads "on" plus a capital as a
    // signal handler.
    readonly property color accent: lerp("accent")
    readonly property color inkOnAccent: lerp("inkOnAccent")
    readonly property color accentTint: lerp("accentTint")
    readonly property color accentTint2: lerp("accentTint2")
    readonly property color danger: lerp("danger")
    readonly property color dangerTint: lerp("dangerTint")
    readonly property color inkOnDanger: lerp("inkOnDanger")
    readonly property color success: lerp("success")
    readonly property color successFill: lerp("successFill")
    readonly property color inkOnSuccess: lerp("inkOnSuccess")
    readonly property color successTint: lerp("successTint")
    readonly property color warning: lerp("warning")
    readonly property color warningTint: lerp("warningTint")
    // Something waits on the user (an agent asking): Coral.
    readonly property color attention: lerp("attention")
    readonly property color attentionTint: lerp("attentionTint")
    // Tooltips and key hints, inverse in both modes.
    readonly property color tip: lerp("tip")
    readonly property color tipInk: lerp("tipInk")
    // Behind modal sheets; the island's shadow while open; at rest.
    readonly property color scrim: lerp("scrim")
    readonly property color shadow: lerp("shadow")
    readonly property color restShadow: lerp("restShadow")
    // A switch's knob; WhatsApp's outgoing bubble (opaque).
    readonly property color knob: lerp("knob")
    readonly property color bubbleOut: lerp("bubbleOut")

    // The crossfade: `from` is what was on screen when the tokens changed,
    // `progress` runs 0 to 1, every token mixes between the two.
    property var from: tokens
    property real progress: 1

    function lerp(name) {
        const b = Qt.color(tokens[name]);
        if (progress >= 1)
            return b;
        const a = Qt.color(from[name]);
        const t = progress;
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    // The colors on screen now, mid-fade included, as the next fade's start.
    function snapshot() {
        const out = {};
        for (const name of Object.keys(tokens))
            out[name] = root[name].toString();
        return out;
    }

    property var shown: tokens
    onTokensChanged: {
        from = progress >= 1 ? shown : snapshot();
        shown = tokens;
        fade.restart();
    }

    NumberAnimation {
        id: fade

        target: root
        property: "progress"
        from: 0
        to: 1
        duration: root.reducedMotion ? 140 : 360
        easing.type: Easing.OutCubic
    }

    // Reduced motion: springs snap, Reveal becomes a short crossfade, lyric
    // lines swap without rolling, equalizers freeze, skeletons stop
    // sweeping, a theme switch fades in 140 ms. ISLA_REDUCED_MOTION=1 or
    // the island setting turns it on; tools may flip it.
    property bool reducedMotion: Quickshell.env("ISLA_REDUCED_MOTION") === "1" || IslaState.reducedMotion

    readonly property string font: "TeX Gyre Heros"
    readonly property string iconFont: "JetBrainsMono Nerd Font Propo"
    // Commands and paths (an agent's prompt).
    readonly property string mono: "JetBrainsMono Nerd Font Mono"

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

    // `a` moved toward `b` by `t` (0 to 1), opaque: hovers and pressed
    // states of solid fills ("a step toward the ink on it").
    function mix(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
    }

    // A translucent `c` (a fill token) laid over the opaque `ground`, as one
    // opaque colour: for a surface colour that animates, since Qt fades a
    // colour's channels apart and an end of another alpha and RGB passes
    // through a darker or lighter colour than both (ui/motion/HoverFill).
    function over(c, ground) {
        return mix(ground, c, c.a);
    }

    // An identity hue (a file kind, a calendar) as a glyph or mark color
    // on this theme: moved toward the ink, hue kept, until it holds `ratio`
    // on every surface it may sit on. A dark theme mostly keeps it as is.
    function legibleTint(hue, ratio) {
        const c = Qt.color(hue);
        const grounds = [sheet, raised, overlay, hover, selected];
        for (let t = 0; t < 1; t += 0.05) {
            const m = Color.mix(c, ink, t);
            if (Color.worst(m, grounds) >= ratio)
                return Qt.rgba(m.r, m.g, m.b, 1);
        }
        return ink;
    }

    // Material Design glyphs shipped in every Nerd Font.
    readonly property Glyphs glyph: Glyphs {}
}
