pragma ComponentBehavior: Bound

// The Power page's first group: Power saver, Balanced and Performance as three buttons, and the line on the mode, or on the app holding it.
import QtQuick
import qs.control.parts
import qs.services.power
import qs.services.state
import qs.ui

// HANDOFF "Slice 4", group "Power mode": three 80 px buttons, 8 apart, the
// mode on the accent; under them a 12 px dim hint (4 above, 12 sides and
// below, 18 px lines). Performance fades out where the machine has none,
// and the keyboard skips it (`stops`, the modes it can reach; activate(i)
// picks stop `i`). The gamepad leads the hint only while Game mode holds
// the mode or a game runs, not for any app's hold.
Group {
    id: group

    property int focusIndex: -1
    readonly property var stops: Power.modes.filter(m => Power.available(m))
    readonly property bool held: Power.held !== null && Power.held.mode === Power.mode && (Power.held.app === "Game mode" || GameMode.clients.length > 0) // i18n: not text

    function activate(i) {
        if (i >= 0 && i < stops.length)
            Power.set(stops[i]);
    }

    Caption {
        text: qsTrId("control.modeGroup.powerMode")
    }

    Row {
        id: buttons

        width: parent.width
        spacing: 8

        Repeater {
            model: Power.modes

            delegate: BigButton {
                required property string modelData

                width: (buttons.width - 16) / 3
                glyph: Power.glyph(modelData)
                title: Power.name(modelData)
                selected: Power.mode === modelData
                available: Power.available(modelData)
                focused: group.focusIndex >= 0 && group.stops[group.focusIndex] === modelData
                onClicked: Power.set(modelData)
            }
        }
    }

    // While an app holds the mode, the gamepad leads its line.
    Item {
        width: parent.width
        height: hint.implicitHeight

        Glyph {
            x: 12
            y: 4
            height: hint.lineHeight
            visible: group.held
            size: 13
            color: Theme.inkDim
            text: Theme.glyph.gamepad
        }
        Text {
            id: hint

            x: group.held ? 12 + 13 + 6 : 12
            width: parent.width - x - 12
            topPadding: 4
            bottomPadding: 12
            wrapMode: Text.WordWrap
            lineHeight: Math.round(18 * Theme.text)
            lineHeightMode: Text.FixedHeight
            text: Power.hint
            textFormat: Text.PlainText
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
