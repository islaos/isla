pragma ComponentBehavior: Bound

// A group of the Power page that a plugin adds (PluginControl): its options as buttons, one of them in place, and its hint.
import QtQuick
import qs.control.parts
import qs.services.plugins.registry
import qs.services.state

// Drawn as the Power mode group above it: 80 px buttons, 8 apart, the one
// in place on the accent, and a 12 px dim hint under them.
Group {
    id: group

    required property var control
    property int focusIndex: -1
    readonly property var options: PluginRegistry.options(control)

    function activate(i) {
        PluginRegistry.pick(control, options[i]?.value ?? "");
    }

    Caption {
        text: group.control.title
    }

    Row {
        id: buttons

        width: parent.width
        spacing: 8

        Repeater {
            model: group.options

            delegate: BigButton {
                required property var modelData
                required property int index

                width: (buttons.width - 8 * (group.options.length - 1)) / group.options.length
                glyph: modelData.glyph
                title: modelData.label
                selected: group.control.current === modelData.value
                available: group.control.available
                focused: group.focusIndex === index
                onClicked: group.activate(index)
            }
        }
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: text !== ""
        topPadding: 4
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: Math.round(18 * Theme.text)
        lineHeightMode: Text.FixedHeight
        text: group.control.hint
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }
}
