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
// walk through them. Images and animations draw directly, PDFs through
// QtQuick.Pdf, text and code through the core's readText, video and audio
// through body/QuickLookMedia.qml, loaded only when needed so a Quickshell
// without QtMultimedia still previews everything else. Drive files stream
// from the core's server or are copied into memory first
// (QuickLookController), a spinner showing until their source is known.
Item {
    id: look

    property var entries: []
    property int index: -1
    readonly property var entry: index >= 0 && index < entries.length ? entries[index] : null
    readonly property bool open: active
    // The arrows the host's layout moves with, for the footer hint.
    property var navKeys: ["Up", "Down"]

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
        return navigationKey(event.key) || actionKey(event);
    }

    // Close, walk and scroll.
    function navigationKey(key) {
        switch (key) {
        case Qt.Key_Escape:
        case Qt.Key_Space:
            hide();
            return true;
        case Qt.Key_Left:
        case Qt.Key_Up:
            go(index - 1);
            return true;
        case Qt.Key_Right:
        case Qt.Key_Down:
            go(index + 1);
            return true;
        case Qt.Key_PageDown:
            scroll(1);
            return true;
        case Qt.Key_PageUp:
            scroll(-1);
            return true;
        }
        return false;
    }

    // Open, pause and copy.
    function actionKey(event) {
        switch (event.key) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            lookController.openDefault();
            return true;
        case Qt.Key_K:
            if (body.shown && body.shown.toggle)
                body.shown.toggle();
            return true;
        case Qt.Key_C:
            return copySelection(event);
        }
        return false;
    }

    // Ctrl+C with text selected in the body.
    function copySelection(event) {
        if (!(event.modifiers & Qt.ControlModifier) || !body.shown || !body.shown.selectedText)
            return false;
        Files.request("copyText", {
            "text": body.shown.selectedText
        });
        return true;
    }

    function scroll(direction) {
        if (body.shown && body.shown.scroll)
            body.shown.scroll(direction);
    }

    // A Drive file shows a spinner while its source is asked, and the
    // glyph card with the reason when it could not be had.
    function viewFor(e) {
        if (lookController.failure !== "")
            return cardView;
        if (lookController.waiting)
            return loadingView;
        const views = {
            "folder": cardView,
            "image": imageView,
            "pdf": pdfView,
            "media": mediaView,
            "text": textView,
            "other": cardView
        };
        return views[lookController.viewKind(e)] || null;
    }

    // Loads the body for `entry` from scratch: every file gets a fresh view
    // (a video stops, a PDF closes) and fresh meta.
    function reload() {
        body.sourceComponent = null;
        lookController.reload(entry);
        body.sourceComponent = viewFor(lookController.current);
    }

    anchors.fill: parent
    z: 50
    visible: progress > 0.001
    onVisibleChanged: {
        if (!visible) {
            body.sourceComponent = null;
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

        onResolved: body.sourceComponent = look.viewFor(lookController.current)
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

    Rectangle {
        id: card

        readonly property real margin: Math.max(12, Math.min(22, look.height * 0.03))

        anchors.centerIn: parent
        width: Math.min(look.width - 2 * margin, Math.max(520, look.width * 0.64))
        height: look.height - 2 * margin
        radius: 22
        color: Theme.overlay
        opacity: look.progress
        scale: 0.96 + 0.04 * look.progress
        clip: true

        // Swallows clicks so they never reach the backdrop.
        MouseArea {
            anchors.fill: parent
            onClicked: look.forceActiveFocus()
        }

        QuickLookHeader {
            id: header

            width: parent.width
            controller: lookController
            onOpenClicked: lookController.openDefault()
            onCloseClicked: look.hide()
        }

        Rectangle {
            id: bodyArea

            y: header.height
            width: parent.width
            height: parent.height - header.height - footer.height
            color: Theme.raised
            clip: true

            Loader {
                id: body

                // The loaded body, untyped: its members (scroll, toggle,
                // selectedText) depend on the kind.
                readonly property var shown: item

                // Demo mode: the whole preview (picture, text, pages, the
                // name on a glyph card) outside ~/Demo.
                layer.enabled: lookController.veiled
                layer.effect: DemoBlur {}

                anchors.fill: parent
            }
        }

        QuickLookFooter {
            id: footer

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            count: look.entries.length
            navKeys: look.navKeys
            opens: !lookController.onDrive
            bodyItem: body.shown
        }
    }

    Component {
        id: cardView

        GlyphCard {
            file: lookController.current
            meta: lookController.meta(lookController.current)
            note: lookController.cardNote()
        }
    }

    Component {
        id: loadingView

        Item {
            PickSpinner {
                anchors.centerIn: parent
                size: 22
            }
        }
    }

    Component {
        id: imageView

        ImageBody {
            file: lookController.current
            meta: lookController.meta(lookController.current)
            source: lookController.source
            playing: look.active
        }
    }

    Component {
        id: pdfView

        PdfBody {
            file: lookController.current
            meta: lookController.meta(lookController.current)
            source: lookController.source
            onDetailLearned: detail => lookController.detail = detail
        }
    }

    Component {
        id: textView

        TextBody {
            file: lookController.current
            meta: lookController.meta(lookController.current)
            answer: lookController.text
        }
    }

    Component {
        id: mediaView

        MediaBody {
            file: lookController.current
            meta: lookController.meta(lookController.current)
            source: lookController.source
            onDurationLearned: ms => lookController.showDuration(ms)
        }
    }
}
