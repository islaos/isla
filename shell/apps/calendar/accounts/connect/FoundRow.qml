// One Google account found in GNOME Online Accounts: glyph disc, email, kind and its switch, or the "Calendar is off" warning with Turn on.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts
import "../accounts.js" as Rules

// Sits 8 px past the column on both sides (mock margin 0 -8) so its hover
// fill frames the content.
Rectangle {
    id: row

    required property var account
    property bool picked: true
    readonly property bool calendarOff: account.state === "calendarOff"

    signal toggled(bool on)
    signal enable

    x: -8
    width: parent ? parent.width + 16 : 392
    implicitHeight: Math.max(52, texts.implicitHeight + 12)
    radius: 14
    color: hover.hovered ? Theme.fill : "transparent"
    border.width: calendarOff ? 1 : 0
    border.color: Theme.dangerTint

    HoverHandler {
        id: hover
    }

    Rectangle {
        id: disc

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: Theme.fill

        Glyph {
            anchors.centerIn: parent
            text: row.account.glyph || ""
            size: 18
            color: row.calendarOff ? Theme.inkFaint : Theme.inkDim
        }
    }

    Column {
        id: texts

        anchors.left: disc.right
        anchors.leftMargin: 12
        anchors.right: trailing.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Text {
            width: parent.width
            text: row.account.email
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }
        Row {
            spacing: 5

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: row.calendarOff
                text: Icons.alertCircle
                size: 13
                color: Theme.danger
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: row.calendarOff ? qsTrId("calendar.foundRow.calendarIsOffInOnline") : Rules.kindLabel(row.account)
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: row.calendarOff ? Theme.danger : Theme.inkFaint
                renderType: Theme.textRendering
            }
        }
    }

    Item {
        id: trailing

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        width: row.calendarOff ? enableButton.implicitWidth : toggle.implicitWidth
        height: 28

        ToggleSwitch {
            id: toggle

            anchors.verticalCenter: parent.verticalCenter
            visible: !row.calendarOff
            checked: row.picked
            label: qsTrId("calendar.foundRow.showInIsla").arg(row.account.email)
            onToggled: on => row.toggled(on)
        }
        ActionButton {
            id: enableButton

            visible: row.calendarOff
            small: true
            text: qsTrId("calendar.foundRow.turnOn")
            onClicked: row.enable()
        }
    }
}
