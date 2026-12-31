// Who signs in: their face and name under the clock; with several accounts the line is a button that opens the account list.
import QtQuick
import qs.greeter.parts
import qs.services.greeter
import qs.services.state
import qs.ui

// 36 px high: the face, the name `fs(15)` bold, and with `GreeterUsers.many`
// a chevron that turns over while the list is out (the mock's Who). One
// account is plain text, no button.
Item {
    id: who

    readonly property bool many: GreeterUsers.many

    implicitHeight: 36
    activeFocusOnTab: many
    Keys.onReturnPressed: if (many)
        GreeterUsers.picking = !GreeterUsers.picking
    Keys.onSpacePressed: if (many)
        GreeterUsers.picking = !GreeterUsers.picking

    Accessible.role: many ? Accessible.Button : Accessible.StaticText
    Accessible.name: many ? qsTrId("greeter.greeterWho.switchAccount").arg(GreeterUsers.person.name) : qsTrId("greeter.greeterWho.signingInAs").arg(GreeterUsers.person.name)
    Accessible.onPressAction: GreeterUsers.picking = !GreeterUsers.picking

    Item {
        id: line

        anchors.horizontalCenter: parent.horizontalCenter
        width: row.width + (who.many ? 12 : 0)
        height: 36

        GreeterPress {
            visible: who.many
            ringed: who.activeFocus
            onClicked: GreeterUsers.picking = !GreeterUsers.picking
        }

        Row {
            id: row

            spacing: 10

            GreeterFace {
                name: GreeterUsers.person.name
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: GreeterUsers.person.name
                font.family: Theme.font
                font.pixelSize: Theme.fs(15)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: who.many
                size: 16
                color: Theme.inkDim
                text: GreeterUsers.picking ? Theme.glyph.chevronUp : Theme.glyph.chevronDown
            }
        }
    }
}
