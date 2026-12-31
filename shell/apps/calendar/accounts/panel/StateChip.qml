// An account's state chip in the panel: Conectada with a green dot, or a tinted chip that opens the fix.
import QtQuick
import qs.services.state

Rectangle {
    id: chip

    required property string accountState
    readonly property bool ok: accountState === "ok"
    readonly property bool bad: !ok && accountState !== "ics"
    readonly property string label: {
        switch (accountState) {
        case "ok":
            return qsTrId("calendar.stateChip.connected");
        case "reauth":
            return qsTrId("calendar.stateChip.signInAgain");
        case "blocked":
            return qsTrId("calendar.stateChip.blocked");
        case "ics":
            return qsTrId("calendar.stateChip.readOnlyIcs");
        case "calendarOff":
            return qsTrId("calendar.stateChip.calendarOff");
        default:
            return qsTrId("calendar.stateChip.error");
        }
    }

    signal clicked

    implicitWidth: row.implicitWidth + (ok ? 9 : 18)
    implicitHeight: 24
    radius: 12
    color: ok ? "transparent" : bad ? Theme.dangerTint : Theme.fill

    Accessible.role: ok ? Accessible.StaticText : Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: chip.clicked()

    Row {
        id: row

        x: chip.ok ? 0 : 9
        anchors.verticalCenter: parent.verticalCenter
        spacing: 5

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            visible: chip.ok
            width: 6
            height: 6
            radius: 3
            color: Theme.success
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: chip.label
            font.family: Theme.font
            font.pointSize: Theme.pt(11.5)
            color: chip.ok ? Theme.inkFaint : chip.bad ? Theme.danger : Theme.inkDim
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: !chip.ok
        cursorShape: Qt.PointingHandCursor
        onClicked: chip.clicked()
    }
}
