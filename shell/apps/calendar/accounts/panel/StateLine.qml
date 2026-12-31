// The line under an account's header when it is not plainly connected: blocked (with See options), access expired, or read through ICS.
import QtQuick
import qs.services.state
import qs.ui
import qs.apps.calendar.accounts.parts

Item {
    id: stateLine

    required property var account
    readonly property string kind: account.state
    readonly property bool bad: kind !== "ics"
    readonly property string message: {
        switch (kind) {
        case "blocked":
            return qsTrId("calendar.stateLine.theAdminBlockedAppAccess");
        case "reauth":
            return qsTrId("calendar.stateLine.accessExpiredShowingWhatWas");
        case "ics":
            return qsTrId("calendar.stateLine.secretAddressUpdatesEvery15");
        case "calendarOff":
            return qsTrId("calendar.stateLine.calendarIsOffInOnline");
        case "apiDisabled":
        case "error":
            return account.reason || qsTrId("calendar.stateLine.couldNotSync");
        default:
            return "";
        }
    }

    signal options

    visible: message !== ""
    implicitHeight: visible ? Math.max(30, body.implicitHeight + 4) : 0

    Glyph {
        id: icon

        x: 8
        anchors.verticalCenter: parent.verticalCenter
        text: stateLine.kind === "blocked" ? Icons.shieldLock : stateLine.kind === "ics" ? Icons.rss : Icons.accountAlert
        size: 14
        color: stateLine.bad ? Theme.danger : Theme.inkFaint
    }
    BodyText {
        id: body

        anchors.left: icon.right
        anchors.leftMargin: 8
        anchors.right: optionsButton.visible ? optionsButton.left : parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        size: 12
        line: 15
        color: stateLine.bad ? Theme.danger : Theme.inkDim
        text: stateLine.message
    }
    ActionButton {
        id: optionsButton

        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        visible: stateLine.kind === "blocked"
        small: true
        text: qsTrId("calendar.stateLine.seeOptions")
        onClicked: stateLine.options()
    }
}
