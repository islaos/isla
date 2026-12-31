// Edit mode's own buttons: Add widget and Reset at the left, Done at the right.
import QtQuick
import qs.glances.parts
import qs.panel.hub
import qs.services.state

Item {
    id: actions

    required property var bar
    readonly property int base: bar.sizes.length

    height: 36

    Row {
        spacing: 6

        PillButton {
            id: add

            glyph: String.fromCodePoint(0xF0415)
            text: qsTrId("panel.editActions.addWidget")
            onClicked: actions.bar.press(actions.base)

            HubRing {
                shown: actions.bar.focusIndex === actions.base
                cornerRadius: add.height / 2
            }
        }

        PillButton {
            id: reset

            glyph: String.fromCodePoint(0xF054C)
            text: qsTrId("panel.editActions.reset")
            label: qsTrId("panel.editActions.resetLayout")
            onClicked: actions.bar.press(actions.base + 1)

            HubRing {
                shown: actions.bar.focusIndex === actions.base + 1
                cornerRadius: reset.height / 2
            }
        }
    }

    PillButton {
        id: done

        anchors.right: parent.right
        glyph: Theme.glyph.check
        text: qsTrId("panel.editActions.done")
        accent: true
        onClicked: actions.bar.press(actions.base + 2)

        HubRing {
            shown: actions.bar.focusIndex === actions.base + 2
            cornerRadius: done.height / 2
        }
    }
}
