// The WhatsApp file picker tray: place chips, a strip of recent tiles, numbered picks and Attach.
import QtQuick
import qs.apps.files.picker.tray
import qs.apps.files.quicklook

// The WhatsApp file picker (mock concept 4, Tray): what fills the second
// body under the pill while the page waits for files. Place chips on top
// (the shelf first when it holds something the page takes), one strip of
// big square tiles sorted newest first, numbered picks in the order they
// were made, Quick Look over `previewHost`, and Attach. State and actions
// live in tray/TrayController.qml, keys in tray/TrayKeys.qml.
//
// The host owns the request: it sets `request` (anything with
// `acceptedMimeTypes`, a FileDialogRequest in the island) and `multiple`,
// and answers it from `answered(paths)`, an array of plain paths in pick
// order or null for a cancel.
Item {
    id: tray

    property var request: null
    property bool multiple: true
    property real factor: 1
    // Where Quick Look opens; the tray is too low for it, so the island
    // passes the pill above.
    property Item previewHost: null
    readonly property bool previewing: quickLook.open

    signal answered(var paths)

    function handleKey(event) {
        return keys.handle(event);
    }

    Keys.onPressed: event => {
        event.accepted = tray.handleKey(event);
    }

    TrayController {
        id: ctrl

        request: tray.request
        multiple: tray.multiple
        look: quickLook
        onAnswered: paths => tray.answered(paths)
        onScrollRequested: at => strip.positionViewAtIndex(at, ListView.Contain)
    }

    TrayKeys {
        id: keys

        controller: ctrl
    }

    // A click anywhere on the tray brings the keyboard back from the page.
    MouseArea {
        anchors.fill: parent
        onPressed: mouse => {
            tray.forceActiveFocus();
            mouse.accepted = false;
        }
    }

    TrayHeader {
        id: header

        x: Math.round(20 * tray.factor)
        width: parent.width - x - Math.round(12 * tray.factor)
        height: Math.round(54 * tray.factor)
        controller: ctrl
        factor: tray.factor
        onFocusRequested: tray.forceActiveFocus()
    }

    TileStrip {
        id: strip

        y: header.height + Math.round(2 * tray.factor)
        width: parent.width
        controller: ctrl
        factor: tray.factor
        trayFocused: tray.activeFocus
        onFocusRequested: tray.forceActiveFocus()
    }

    // Loading, empty and failed folders.
    TrayStatus {
        anchors.fill: strip
        controller: ctrl
        factor: tray.factor
    }

    TrayFooter {
        anchors.fill: parent
        controller: ctrl
        factor: tray.factor
    }

    QuickLook {
        id: quickLook

        parent: tray.previewHost || tray
        navKeys: ["Left", "Right"] // i18n: not text
        onMoved: at => ctrl.moveTo(at)
        onClosed: tray.forceActiveFocus()
    }
}
