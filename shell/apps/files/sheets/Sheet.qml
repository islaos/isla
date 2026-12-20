// Base modal card over the Desk: dims behind, takes the keyboard, emits `dismissed`.
import QtQuick
import qs.services.state
import qs.ui

// A modal card over the Desk (properties, confirmations, conflicts): dims
// what is behind, eats its clicks, and takes the keyboard while open. Esc
// or a click on the dim area emits `dismissed`; the owner decides what that
// means. Children go into the card's column.
Item {
    id: sheet

    property bool open: false
    property real cardWidth: 420
    // Spring-driven entry (the mock's Pop): 0 closed, 1 open, a little overshoot.
    readonly property real progress: Math.max(0, Math.min(1, pop.value))
    // Where the content pane starts (right of the sidebar): the scrim and
    // the card sit on the pane, the sidebar stays lit and inert.
    property real paneX: 0
    default property alias content: column.data

    // Esc or a click outside.
    signal dismissed
    // Return or Enter with no focused button: the sheet's main action.
    signal accepted

    anchors.fill: parent
    visible: pop.value > 0.01 || open
    z: 50

    onOpenChanged: {
        if (open)
            scope.forceActiveFocus();
    }

    Spring {
        id: pop

        target: sheet.open ? 1 : 0
        response: 0.3
        dampingFraction: 0.8
        epsilon: 0.002
        window: sheet.Window.window
    }

    // The sidebar: lit, inert, and a click on it closes the dialog.
    MouseArea {
        width: sheet.paneX
        height: parent.height
        acceptedButtons: Qt.AllButtons
        onClicked: sheet.dismissed()
        onWheel: wheel => wheel.accepted = true
    }

    Rectangle {
        x: sheet.paneX
        width: sheet.width - sheet.paneX
        height: parent.height
        color: Theme.scrim
        opacity: sheet.progress

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: sheet.dismissed()
            onWheel: wheel => wheel.accepted = true
        }
    }

    Rectangle {
        id: card

        // Centred across the pane, 120 from the top (the mock's Pop).
        x: sheet.paneX + (sheet.width - sheet.paneX - width) / 2
        y: Math.max(20, Math.min(120, (sheet.height - height) / 2))
        width: Math.min(sheet.cardWidth, sheet.width - sheet.paneX - 40)
        height: Math.min(column.implicitHeight + 40, sheet.height - 40)
        radius: 24
        color: Theme.overlay
        opacity: sheet.progress
        transformOrigin: Item.Top
        scale: 0.96 + 0.04 * pop.value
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
