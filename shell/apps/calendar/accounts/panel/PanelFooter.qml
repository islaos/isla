// The panel's footer: "+ Connect another account" and the default account chip with its menu, or the wait for GNOME's panel.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Item {
    id: footer

    property bool waiting: false
    property var defaultAccount: null
    // The accounts new events may go to.
    property var choices: []
    property bool menuOpen: false

    signal add
    signal cancel
    signal toggleMenu
    signal setDefault(string id)

    implicitHeight: 30
    z: menuOpen ? 5 : 0

    // The wait: spinner, line, Cancelar.
    Item {
        anchors.fill: parent
        visible: footer.waiting

        Glyph {
            id: spinner

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.loading
            size: 16
            color: Theme.accent

            RotationAnimator on rotation {
                from: 0
                to: 360
                duration: 1000
                loops: Animation.Infinite
                running: footer.waiting && spinner.visible && !Theme.reducedMotion
            }
        }
        Text {
            anchors.left: spinner.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: qsTrId("calendar.panelFooter.waitingForOnlineAccounts")
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
        ActionButton {
            anchors.right: parent.right
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            small: true
            ghost: true
            text: qsTrId("calendar.panelFooter.cancel")
            onClicked: footer.cancel()
        }
    }

    ActionButton {
        anchors.verticalCenter: parent.verticalCenter
        visible: !footer.waiting
        small: true
        ghost: true
        padStart: 8
        glyph: Icons.plus
        text: qsTrId("calendar.panelFooter.connectAnotherAccount")
        onClicked: footer.add()
    }

    Rectangle {
        id: chip

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: !footer.waiting && !!footer.defaultAccount
        width: chipRow.implicitWidth + 19
        height: 26
        radius: 13
        color: "transparent"

        Row {
            id: chipRow

            x: 11
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: qsTrId("calendar.panelFooter.defaultAccount").arg(footer.defaultAccount ? footer.defaultAccount.label : "")
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: chipMouse.containsMouse ? Theme.ink : Theme.inkFaint
                renderType: Theme.textRendering
            }
            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                text: Icons.chevronDown
                size: 15
                color: chipMouse.containsMouse ? Theme.ink : Theme.inkFaint
            }
        }
        MouseArea {
            id: chipMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: footer.toggleMenu()
        }
    }

    MenuPanel {
        anchors.right: parent.right
        y: -height - 14
        width: 280
        visible: footer.menuOpen
        items: [
            {
                header: qsTrId("calendar.panelFooter.whereNewEventsAreCreated")
            }
        ].concat(footer.choices.map(a => ({
                    glyph: a.glyph,
                    text: a.label,
                    shortcut: a.email,
                    checked: a.isDefault
                })))
        onTriggered: i => footer.setDefault(footer.choices[i - 1].id)
    }
}
