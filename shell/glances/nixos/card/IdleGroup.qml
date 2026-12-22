// The NixOS card's group at rest: what Switch does, and the Switch button.
import QtQuick
import qs.control.parts as Control
import qs.services.nixos
import qs.services.state

// Raised, radius 22, padding 16, 12 between: the line, then Switch
// (primary, 36, the sync glyph) at the right. One deliberate click: the
// line says polkit asks for the password before anything changes, which
// is the confirm step.
Item {
    id: group

    property string focusKey: ""

    signal acted(string key)

    width: parent ? parent.width : 0
    implicitHeight: content.implicitHeight + 32

    Rectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
    }

    Column {
        id: content

        x: 16
        y: 16
        width: group.width - 32
        spacing: 12

        Text {
            width: parent.width
            text: qsTr("Builds this computer's configuration and switches to it. It asks for your password before anything changes.")
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Item {
            width: parent.width
            height: button.height

            Control.PillButton {
                id: button

                anchors.right: parent.right
                primary: true
                glyph: Theme.glyph.sync
                text: qsTr("Switch")
                available: NixSwitch.canSwitch
                focused: group.focusKey === "switch"
                onClicked: group.acted("switch")
            }
        }
    }
}
