pragma ComponentBehavior: Bound

// "Also in Online Accounts": Google accounts in GNOME that Isla does not show, each with Show (or Turn on when its Calendar is off).
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts
import "../accounts.js" as Rules

Rectangle {
    id: list

    property var accounts: []

    signal show(string id)
    signal enable(string id)

    implicitHeight: column.implicitHeight + 12
    radius: 18
    color: "transparent"
    border.width: 1
    border.color: Theme.line

    Column {
        id: column

        x: 6
        y: 6
        width: parent.width - 12
        spacing: 2

        Text {
            leftPadding: 8
            topPadding: 4
            text: qsTrId("calendar.availableList.alsoInOnlineAccounts")
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: Theme.inkFaint
            renderType: Theme.textRendering
        }
        Repeater {
            model: list.accounts

            Item {
                id: entry

                required property var modelData
                readonly property bool off: modelData.state === "calendarOff"

                width: column.width
                height: Math.max(44, texts.implicitHeight + 8)

                Rectangle {
                    id: tile

                    x: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    radius: 15
                    color: Theme.fill

                    Glyph {
                        anchors.centerIn: parent
                        text: entry.modelData.glyph || ""
                        size: 16
                        color: Theme.inkDim
                    }
                }
                Column {
                    id: texts

                    anchors.left: tile.right
                    anchors.leftMargin: 10
                    anchors.right: button.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        text: entry.modelData.email
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pointSize: Theme.pt(13.5)
                        font.weight: Font.Bold
                        color: Theme.ink
                        renderType: Theme.textRendering
                    }
                    Text {
                        text: entry.off ? qsTrId("calendar.availableList.calendarIsOffInOnline") : Rules.kindLabel(entry.modelData)
                        font.family: Theme.font
                        font.pointSize: Theme.pt(11.5)
                        color: Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                }
                ActionButton {
                    id: button

                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    small: true
                    text: entry.off ? qsTrId("calendar.availableList.turnOn") : qsTrId("calendar.availableList.show")
                    onClicked: entry.off ? list.enable(entry.modelData.id) : list.show(entry.modelData.id)
                }
            }
        }
    }
}
