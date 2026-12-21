// The account list that takes the password form's place when the machine has several accounts: a row each, the current one marked.
import QtQuick
import qs.greeter.parts
import qs.services.greeter
import qs.services.state
import qs.ui

// Rows 56 high, 4 apart (the mock's UserList): face 36, the name `fs(14)`
// bold over the login `fs(12)` `inkDim`, the current account on
// `accentTint` with a check. Tab walks the rows, Return picks one.
Column {
    id: list

    signal picked(string id)

    spacing: 4

    Repeater {
        model: GreeterUsers.people

        delegate: Item {
            id: entry

            required property var modelData
            readonly property bool current: modelData.id === GreeterUsers.current

            readonly property var host: parent

            width: host.width
            height: 56
            activeFocusOnTab: true
            Keys.onReturnPressed: host.picked(modelData.id)
            Keys.onEnterPressed: host.picked(modelData.id)
            Keys.onSpacePressed: host.picked(modelData.id)

            Accessible.role: Accessible.Button
            Accessible.name: modelData.name + ", " + modelData.handle
            Accessible.checked: current
            Accessible.onPressAction: host.picked(modelData.id)

            Rectangle {
                anchors.fill: parent
                radius: 18
                color: Theme.accentTint
                visible: entry.current
            }
            GreeterPress {
                ringed: entry.activeFocus
                hover: entry.current ? Theme.accentTint : Theme.fill
                onClicked: entry.host.picked(entry.modelData.id)
            }
            GreeterFace {
                x: 10
                anchors.verticalCenter: parent.verticalCenter
                name: entry.modelData.name
            }
            Column {
                x: 58
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    text: entry.modelData.name
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Text {
                    text: entry.modelData.handle
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }
            Glyph {
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                visible: entry.current
                size: 16
                color: Theme.accent
                text: Theme.glyph.check
            }
        }
    }
}
