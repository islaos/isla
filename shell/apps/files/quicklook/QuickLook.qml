pragma ComponentBehavior: Bound
// Quick Look (Space): previews a file large over its host, walking entries with the arrows.
import QtQuick
import qs.apps.files
import qs.apps.files.quicklook.body
import qs.apps.files.picker
import qs.apps.files.widgets
import qs.services.state

// Quick Look (Space): the file large over its host without leaving it. One
// overlay for the Desk, search and the WhatsApp picker: the host hands over
// its entries and the index on `show`, and follows `moved` as the arrows
// walk through them. Images, animations and video are decoded by the
// sandboxed isla-wallpaper-player (Isla.Viewer's ViewImage and ViewVideo,
// through qs.apps.viewer.native), so the island never parses them; audio
// has no preview yet. PDFs go through QtQuick.Pdf, text and code through
// the core's readText. Drive files are copied into memory first
// (QuickLookController), a spinner showing until their source is known.
Item {
    id: look

    property var entries: []
    property int index: -1
    readonly property var entry: index >= 0 && index < entries.length ? entries[index] : null
    readonly property bool open: active
    // The arrows the host's layout moves with, for the footer hint.
    property var navKeys: ["Up", "Down"] // i18n: not text

    property bool active: false
    property real progress: active ? 1 : 0

    signal closed
    signal moved(int index)

    function show(list, at) {
        entries = list || [];
        index = Math.max(0, Math.min(at, entries.length - 1));
        active = true;
        reload();
        forceActiveFocus();
    }

    function hide() {
        if (!active)
            return;
        active = false;
        closed();
    }

    function go(at) {
        if (at < 0 || at >= entries.length || at === index)
            return;
        index = at;
        moved(at);
    }

    // True when the key was consumed.
    function handleKey(event) {
        return keys.handleKey(event);
    }

    function scroll(direction) {
        keys.scroll(direction);
    }

    QuickLookKeys {
        id: keys

        host: look
        body: card.body
        controller: lookController
    }

    // A Drive file shows a spinner while its source is asked, and the
    // glyph card with the reason when it could not be had.
    function viewFor(e) {
        if (lookController.failure !== "")
            return views.cardView;
        if (lookController.waiting)
            return views.loadingView;
        const byKind = {
            "folder": views.cardView,
            "image": views.imageView,
            "pdf": views.pdfView,
            "media": views.mediaView,
            "text": views.textView,
            "other": views.cardView
        };
        return byKind[lookController.viewKind(e)] || null;
    }

    // Loads the body for `entry` from scratch: every file gets a fresh view
    // (a video stops, a PDF closes) and fresh meta.
    function reload() {
        card.body.sourceComponent = null;
        lookController.reload(entry);
        card.body.sourceComponent = viewFor(lookController.current);
    }

    anchors.fill: parent
    z: 50
    visible: progress > 0.001
    onVisibleChanged: {
        if (!visible) {
            card.body.sourceComponent = null;
            lookController.current = null;
        }
    }
    onEntryChanged: {
        if (active && entry !== lookController.current)
            reload();
    }

    Keys.onPressed: event => {
        event.accepted = look.handleKey(event);
    }

    Behavior on progress {
        NumberAnimation {
            duration: look.active ? 260 : 150
            easing.type: look.active ? Easing.OutCubic : Easing.InQuad
        }
    }

    QuickLookController {
        id: lookController

        onResolved: card.body.sourceComponent = look.viewFor(lookController.current)
    }

    // The host dims under the card; a click on it closes.
    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: look.progress

        MouseArea {
            anchors.fill: parent
            enabled: look.active
            onClicked: look.hide()
            onWheel: wheel => wheel.accepted = true
        }
    }

    QuickLookCard {
        id: card

        host: look
        controller: lookController
    }

    QuickLookViews {
        id: views

        host: look
        controller: lookController
    }
}
