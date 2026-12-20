// An app's icon drawn twice, the white glyph tinted ink and the app's tile, crossfaded by `tile`.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.services.state
import qs.ui

// The flier's picture: a small icon is the hub's mono glyph, a landed one
// the colored tile. An app with no icon in the theme draws its Nerd Font glyph.
Item {
    id: mark

    property var app: null
    // 0 the mono glyph, 1 the tile.
    property real tile: 0

    readonly property string mono: app && app.icon !== "" ? Quickshell.iconPath("isla-mono-" + app.icon, true) : ""
    readonly property string colored: app && app.icon !== "" ? Quickshell.iconPath(app.icon, true) : ""

    IconImage {
        anchors.fill: parent
        anchors.margins: parent.width * 0.18
        visible: mark.mono !== ""
        opacity: 1 - mark.tile
        source: mark.mono
        layer.enabled: visible
        layer.effect: MultiEffect {
            colorization: 1
            colorizationColor: Theme.ink
        }
    }

    Glyph {
        anchors.centerIn: parent
        visible: mark.mono === "" && mark.app !== null
        opacity: 1 - mark.tile
        size: mark.width * 0.56
        text: mark.app ? mark.app.glyph : ""
    }

    IconImage {
        anchors.fill: parent
        visible: mark.colored !== ""
        opacity: mark.tile
        source: mark.colored
    }
}
