// Print sheet: picks a CUPS printer and options over IPP and follows each job to the end.
import QtQuick
import qs.services.state

// Print: a sheet over its host for `paths`. The core speaks IPP to the
// local CUPS: printers (the default first), what the chosen one supports,
// one job per file, then each job's state as it moves until it ends, with
// a Cancel while it can still be stopped. This file is the sheet itself
// (open, close, keys, card); PrintController holds the state and requests.
Item {
    id: sheet

    property var paths: []
    readonly property bool open: active
    // Jobs wait in the queue as held (job-hold-until): for testing against
    // a real printer without printing anything.
    property bool hold: false

    property bool active: false
    property real progress: active ? 1 : 0

    signal closed

    function show(list) {
        paths = list || [];
        active = true;
        printing.load(paths);
        forceActiveFocus();
    }

    function hide() {
        if (!active)
            return;
        active = false;
        closed();
    }

    // Only Esc: paper and ink are not spent on a stray Enter, Print takes
    // a click.
    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            hide();
            return true;
        }
        return false;
    }

    anchors.fill: parent
    z: 50
    visible: progress > 0.001

    Keys.onPressed: event => {
        event.accepted = sheet.handleKey(event);
    }

    Behavior on progress {
        NumberAnimation {
            duration: sheet.active ? 260 : 150
            easing.type: sheet.active ? Easing.OutCubic : Easing.InQuad
        }
    }

    PrintController {
        id: printing

        hold: sheet.hold
        onSubmitted: Qt.callLater(() => body.showEnd())
    }

    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.6 * sheet.progress

        MouseArea {
            anchors.fill: parent
            enabled: sheet.active
            onClicked: sheet.hide()
            onWheel: wheel => wheel.accepted = true
        }
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: Math.min(sheet.width - 32, 600)
        height: Math.min(sheet.height - 32, header.height + body.contentHeight + footer.height + 12)
        radius: 22
        color: Qt.rgba(Theme.ink.r * 0.11, Theme.ink.g * 0.11, Theme.ink.b * 0.11, 1)
        opacity: sheet.progress
        scale: 0.96 + 0.04 * sheet.progress
        clip: true

        MouseArea {
            anchors.fill: parent
            onClicked: sheet.forceActiveFocus()
        }

        PrintHeader {
            id: header

            width: parent.width
            files: printing.files
            onCloseClicked: sheet.hide()
        }

        PrintBody {
            id: body

            y: header.height
            width: parent.width
            height: parent.height - header.height - footer.height
            controller: printing
            onEditingFinished: sheet.forceActiveFocus()
        }

        PrintFooter {
            id: footer

            anchors.bottom: parent.bottom
            width: parent.width
            controller: printing
            onCloseClicked: sheet.hide()
        }
    }
}
