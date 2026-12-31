// The Appearance group: light or dark, where the palette's colors come from with its swatches, and that source's own choice; hosted by the Wallpaper card and the Settings app's Appearance.
import QtQuick
import qs.control.states
import qs.control.parts
import qs.services.palette
import qs.services.state
import qs.settings
import "lines.js" as Lines

// HANDOFF slice 8, "Appearance". While Isla writes the palette (ThemePalette.writer)
// every control writes through ThemePalette; with the writer off,
// Appearance stays the island's own mode and the palette rows show
// colors.json read only, saying why. Keys: one stop per segmented control
// (Appearance, Colors from, then the source's own), `focusIndex` the
// focused one (-1 none); adjust(i, dir) is Left and Right on it.
Group {
    id: group

    property int focusIndex: -1
    readonly property bool owner: ThemePalette.writer
    // The source's own choice: Scheme or a built-in palette.
    readonly property bool hasChoice: owner && ThemePalette.source !== "custom"
    readonly property int stops: owner ? (hasChoice ? 3 : 2) : 1

    function adjust(i, dir) {
        [appearance, source, ThemePalette.source === "wallpaper" ? scheme : builtins][i]?.move(dir);
        return true;
    }

    ChoiceRow {
        glyph: Theme.glyph.themeLightDark
        title: qsTrId("appearance.appearanceGroup.appearance")
        nixKey: "appearance" // i18n: not text
        sub: group.owner ? (IslaState.keyText("dark") ? qsTrId("appearance.appearanceGroup.switchesGtkAndAppsFollow").arg(IslaState.keyText("dark")) : qsTrId("appearance.appearanceGroup.gtkAndAppsFollow")) : qsTrId("appearance.appearanceGroup.theIslandsOwnMode") // i18n: not text

        Segmented {
            id: appearance

            focused: group.focusIndex === 0
            label: qsTrId("appearance.appearanceGroup.appearance")
            options: [["auto", qsTrId("appearance.appearanceGroup.automatic")], ["light", qsTrId("appearance.appearanceGroup.light")], ["dark", qsTrId("appearance.appearanceGroup.dark")]]
            current: IslaState.appearance
            onPicked: value => group.owner ? ThemePalette.pickAppearance(value) : IslaState.setIslandPref("appearance", value)
        }
    }

    ChoiceRow {
        glyph: Theme.glyph.palette
        title: qsTrId("appearance.appearanceGroup.colorsFrom")
        nixKey: "paletteSource" // i18n: not text
        // i18n: not text
        sub: group.owner ? Lines.source(ThemePalette.source, ThemePalette.builtinOptions.find(o => o[0] === ThemePalette.builtin)?.[1] ?? "Laguna") : qsTrId("appearance.appearanceGroup.colorsJsonAsItIs")

        Segmented {
            id: source

            focused: group.focusIndex === 1
            label: qsTrId("appearance.appearanceGroup.colorsFrom")
            available: group.owner
            options: [["wallpaper", qsTrId("appearance.appearanceGroup.wallpaper")], ["builtin", qsTrId("appearance.appearanceGroup.builtIn")], ["custom", qsTrId("appearance.appearanceGroup.custom")]]
            current: group.owner ? ThemePalette.source : ""
            onPicked: value => ThemePalette.set("paletteSource", value)
        }

        below: Column {
            width: parent.width
            spacing: 12

            Swatches {
                colors: ThemePalette.swatches
            }
            LoadingBar {
                width: 28 * 5 + 8 * 4
                visible: ThemePalette.loading
            }
            ErrorLine {
                text: group.owner ? Lines.problem(ThemePalette.problem) : ""
            }
            Text {
                width: parent.width
                visible: !group.owner
                wrapMode: Text.WordWrap
                lineHeight: 1.5
                text: qsTrId("appearance.appearanceGroup.islasPaletteWriterIsOff")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    ChoiceRow {
        visible: group.owner && ThemePalette.source === "wallpaper"
        title: qsTrId("appearance.appearanceGroup.scheme")
        nixKey: "paletteScheme" // i18n: not text
        sub: qsTrId("appearance.appearanceGroup.howMatugenReadsTheWallpaper")

        Segmented {
            id: scheme

            focused: group.focusIndex === 2
            label: qsTrId("appearance.appearanceGroup.scheme")
            options: [["tonal-spot", qsTrId("appearance.appearanceGroup.tonalSpot")], ["vibrant", qsTrId("appearance.appearanceGroup.vibrant")], ["monochrome", qsTrId("appearance.appearanceGroup.monochrome")]]
            current: ThemePalette.scheme
            onPicked: value => ThemePalette.set("paletteScheme", value)
        }
    }

    ChoiceRow {
        visible: group.owner && ThemePalette.source === "builtin"
        title: qsTrId("appearance.appearanceGroup.palette")
        nixKey: "paletteBuiltin" // i18n: not text
        sub: qsTrId("appearance.appearanceGroup.islasOwnPalettes")

        Segmented {
            id: builtins

            focused: group.focusIndex === 2
            label: qsTrId("appearance.appearanceGroup.palette")
            options: ThemePalette.builtinOptions
            current: ThemePalette.builtin
            onPicked: value => ThemePalette.set("paletteBuiltin", value)
        }
    }
}
