// Isla Viewer's toast at the well's foot: "Moved to Trash" with Undo (Ctrl+Z) for 8 s, "Copied" and errors for a moment, and the zoom hint the first zoom of a session shows for 3 s.
import QtQuick
import QtQuick.Effects
import qs.apps.viewer
import qs.apps.viewer.parts
import qs.services.state
import qs.ui

// The mock's `.toast`: 40 tall, radius 20, `overlay` with the island's
// shadow, padding 0 4 0 16 (16 each side without Undo), gap 12, 13 text;
// Move to Trash's glyph 16 dim before its words; Undo a 32 tall fill
// button with its key 11 dim. It follows Viewer's toast (a new one
// restarts the timer); the hint comes when `port` first zooms past fit.
Item {
    id: toast

    property var port: null
    property bool hint: false

    readonly property bool zoomed: port !== null && port.zoomed
    readonly property string text: hint ? qsTrId("viewer.viewerToast.scrollToZoomDragTo") : Viewer.toastText
    readonly property bool undo: !hint && Viewer.toastUndo
    readonly property bool shown: timer.running && text !== ""

    width: row.implicitWidth + (undo ? 20 : 32)
    height: 40
    opacity: shown ? 1 : 0
    // Not `opacity > 0`: that binding would run on every frame of the fade.
    visible: shown || fade.running

    onZoomedChanged: {
        if (!zoomed || Viewer.hinted)
            return;
        Viewer.hinted = true;
        hint = true;
        timer.interval = 3000;
        timer.restart();
    }

    Connections {
        target: Viewer

        function onToastSerialChanged() {
            toast.hint = false;
            timer.interval = Viewer.toastUndo ? 8000 : 2600;
            timer.restart();
        }
    }

    Timer {
        id: timer

        onTriggered: {
            toast.hint = false;
            if (Viewer.toastUndo)
                Viewer.toastText = "";
        }
    }

    Behavior on opacity {
        NumberAnimation {
            id: fade

            duration: Theme.reducedMotion ? 0 : 180
            easing.type: Easing.OutCubic
        }
    }

    RectangularShadow {
        anchors.fill: parent
        radius: 20
        blur: 24
        offset.y: 8
        color: Theme.shadow
    }
    Rectangle {
        anchors.fill: parent
        radius: 20
        color: Theme.overlay
    }

    Row {
        id: row

        x: 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 12

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                visible: toast.undo
                size: 16
                color: Theme.inkDim
                text: Theme.glyph.trashCanOutline
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: toast.text
                textFormat: Text.PlainText
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                renderType: Theme.textRendering
                Accessible.role: Accessible.AlertMessage
                Accessible.name: text
            }
        }
        TextButton {
            anchors.verticalCenter: parent.verticalCenter
            visible: toast.undo
            glyph: Theme.glyph.undo
            text: qsTrId("viewer.viewerToast.undo")
            hint: "Ctrl+Z" // i18n: not text
            onClicked: Viewer.undo()
        }
    }
}
