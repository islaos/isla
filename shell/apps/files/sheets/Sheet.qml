// Base modal card over the Desk: dims behind, takes the keyboard, emits `dismissed`.
import QtQuick
import qs.services.state

// A modal card over the Desk (properties, confirmations, conflicts): dims
// what is behind, eats its clicks, and takes the keyboard while open. Esc
// or a click on the dim area emits `dismissed`; the owner decides what that
// means. Children go into the card's column.
Item {
    id: sheet

    property bool open: false
    property real cardWidth: 420
    property real progress: open ? 1 : 0
    default property alias content: column.data

    // Esc or a click outside.
    signal dismissed
    // Return or Enter with no focused button: the sheet's main action.
    signal accepted

    anchors.fill: parent
    visible: progress > 0.01
    z: 50

    onOpenChanged: {
        if (open)
            scope.forceActiveFocus();
    }

    Behavior on progress {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.55 * sheet.progress

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: sheet.dismissed()
            onWheel: wheel => wheel.accepted = true
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: Math.min(sheet.cardWidth, sheet.width - 40)
        height: Math.min(column.implicitHeight + 40, sheet.height - 40)
        radius: 22
        color: Qt.tint(Theme.pill, Qt.alpha(Theme.ink, 0.08))
        opacity: sheet.progress
        scale: 0.96 + 0.04 * sheet.progress
        clip: true

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        FocusScope {
            id: scope

            anchors.fill: parent
            Keys.onEscapePressed: sheet.dismissed()
            Keys.onReturnPressed: sheet.accepted()
            Keys.onEnterPressed: sheet.accepted()

            Column {
                id: column

                x: 20
                y: 20
                width: card.width - 40
                spacing: 12
            }
        }
    }
}
