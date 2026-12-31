// An account block's 44 px header: glyph tile, label with the Default tag, email, state chip, eye toggle and the menu button.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Item {
    id: header

    required property var account
    property bool menuOpen: false

    signal fix
    signal eye
    signal menu

    implicitHeight: Math.max(44, texts.implicitHeight + 8)

    Item {
        id: lead

        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.right: chip.left
        anchors.rightMargin: 10
        height: parent.height
        opacity: header.account.hidden ? 0.55 : 1

        Rectangle {
            id: tile

            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            radius: 15
            color: Theme.fill

            Glyph {
                anchors.centerIn: parent
                text: header.account.glyph || ""
                size: 16
                color: Theme.inkDim
            }
        }
        Column {
            id: texts

            anchors.left: tile.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Row {
                width: parent.width
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: header.account.label
                    font.family: Theme.font
                    font.pointSize: Theme.pt(13.5)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: header.account.isDefault
                    width: tagText.implicitWidth + 14
                    height: 18
                    radius: 9
                    color: Theme.accentTint

                    Text {
                        id: tagText

                        anchors.centerIn: parent
                        text: qsTrId("calendar.accountHeader.default")
                        font.family: Theme.font
                        font.pointSize: Theme.pt(10.5)
                        font.weight: Font.Bold
                        color: Theme.accent
                        renderType: Theme.textRendering
                    }
                }
            }
            Text {
                width: parent.width
                text: header.account.email
                elide: Text.ElideRight
                font.family: Theme.font
                font.pointSize: Theme.pt(11.5)
                color: Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    StateChip {
        id: chip

        anchors.right: eyeButton.visible ? eyeButton.left : dots.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        accountState: header.account.state
        onClicked: header.fix()
    }
    CircleButton {
        id: eyeButton

        anchors.right: dots.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: header.account.state !== "blocked"
        diameter: 28
        glyphSize: 15
        quiet: true
        faint: header.account.hidden
        glyph: header.account.hidden ? Icons.eyeOff : Icons.eye
        label: (header.account.hidden ? qsTrId("calendar.accountHeader.showTheCalendarsOf") : qsTrId("calendar.accountHeader.hideTheCalendarsOf")).arg(header.account.label)
        onClicked: header.eye()
    }
    CircleButton {
        id: dots

        anchors.right: parent.right
        anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        diameter: 28
        glyphSize: 15
        quiet: !header.menuOpen
        pinHover: header.menuOpen
        glyph: Icons.dots
        label: qsTrId("calendar.accountHeader.moreActionsFor").arg(header.account.label)
        onClicked: header.menu()
    }
}
