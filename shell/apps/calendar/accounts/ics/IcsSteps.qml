// The three numbered steps to find a calendar's secret iCal address, with Open for Google Calendar's settings.
import QtQuick
import qs.services.state
import qs.apps.calendar.accounts.parts

Column {
    id: steps

    required property string email

    spacing: 8

    Item {
        width: parent.width
        implicitHeight: Math.max(28, first.implicitHeight)

        NumDot {
            anchors.verticalCenter: parent.verticalCenter
            text: "1"
        }
        BodyText {
            id: first

            x: 32
            width: parent.width - x - open.width - 10
            anchors.verticalCenter: parent.verticalCenter
            line: 17
            text: qsTr("Open Google Calendar in the browser as %1").arg(steps.email)
        }
        ActionButton {
            id: open

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            small: true
            glyph: Icons.openInNew
            text: qsTr("Open")
            onClicked: Qt.openUrlExternally("https://calendar.google.com/calendar/r/settings?authuser=" + encodeURIComponent(steps.email))
        }
    }
    Item {
        width: parent.width
        implicitHeight: Math.max(28, second.implicitHeight)

        NumDot {
            anchors.verticalCenter: parent.verticalCenter
            text: "2"
        }
        BodyText {
            id: second

            x: 32
            width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            line: 17
            text: qsTr("Calendar settings &gt; Integrate calendar &gt; <font color=\"%1\"><b>Secret address in iCal format</b></font>").arg(Theme.ink)
        }
    }
    Item {
        width: parent.width
        implicitHeight: 28

        NumDot {
            anchors.verticalCenter: parent.verticalCenter
            text: "3"
        }
        BodyText {
            x: 32
            anchors.verticalCenter: parent.verticalCenter
            line: 17
            text: qsTr("Copy the address and paste it here")
        }
    }
}
