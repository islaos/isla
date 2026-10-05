// Quick Look (Space): previews a file large over its host, walking entries with the arrows.
import QtQuick
import QtQuick.Pdf
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// Quick Look (Space): the file large over its host without leaving it. One
// overlay for the Desk, search and the WhatsApp picker: the host hands over
// its entries and the index on `show`, and follows `moved` as the arrows
// walk through them. Images and animations draw directly, PDFs through
// QtQuick.Pdf, text and code through the core's readText, video and audio
// through QuickLookMedia.qml, loaded only when needed so a Quickshell
// without QtMultimedia still previews everything else.
Item {
    id: look

    property var entries: []
    property int index: -1
    readonly property var entry: index >= 0 && index < entries.length ? entries[index] : null
    readonly property bool open: active
    // The arrows the host's layout moves with, for the footer hint.
    property var navKeys: ["Up", "Down"]

    property bool active: false
    // The entry the body shows; set when it loads, so a body never sees the
    // next file before it is replaced.
    property var current: null
    // Extra meta the body learns (pages, duration).
    property string detail: ""
    // The default app's name for the Open button.
    property string appName: ""
    // readText's answer for `current`.
    property var text: ({
            "path": "",
            "text": "",
            "truncated": false,
            "binary": false,
            "error": ""
        })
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

    function openDefault() {
        if (current)
            Files.request("open", {
                "paths": [current.path]
            });
    }

    function handleKey(event) {
        const ctrl = event.modifiers & Qt.ControlModifier;
        switch (event.key) {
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
        case Qt.Key_Return:
        case Qt.Key_Enter:
            openDefault();
            return true;
        case Qt.Key_K:
            if (body.item && body.item.toggle)
                body.item.toggle();
            return true;
        case Qt.Key_C:
            if (ctrl && body.item && body.item.selectedText) {
                Files.request("copyText", {
                    "text": body.item.selectedText
                });
                return true;
            }
            return false;
        }
        return false;
    }

    function scroll(direction) {
        if (body.item && body.item.scroll)
            body.item.scroll(direction);
    }

    function isText(e) {
        const mime = e.mime || "";
        return e.kind === "text" || e.kind === "code" || mime.startsWith("text/") || /json|xml|yaml|toml|javascript|x-sh|x-shellscript/.test(mime);
    }

    function viewFor(e) {
        if (!e)
            return null;
        if (e.dir)
            return folderView;
        if (e.kind === "image")
            return imageView;
        if (e.kind === "pdf")
            return pdfView;
        if (e.kind === "video" || e.kind === "audio")
            return mediaView;
        if (isText(e))
            return textView;
        return otherView;
    }

    // Loads the body for `entry` from scratch: every file gets a fresh view
    // (a video stops, a PDF closes) and fresh meta.
    function reload() {
        body.sourceComponent = null;
        current = entry;
        detail = "";
        appName = "";
        if (current === null)
            return;
        const path = current.path;
        if (!current.dir)
            Files.request("apps", {
                "path": path
            }, (ok, result) => {
                if (!ok || !look.current || look.current.path !== path)
                    return;
                const app = result.apps.find(a => a.default);
                look.appName = app ? app.name : "";
            });
        if (viewFor(current) === textView) {
            text = {
                "path": "",
                "text": "",
                "truncated": false,
                "binary": false,
                "error": ""
            };
            Files.request("readText", {
                "path": path,
                "max": 262144
            }, (ok, result) => {
                if (!look.current || look.current.path !== path)
                    return;
                look.text = ok ? Object.assign({
                    "path": path,
                    "error": ""
                }, result) : {
                    "path": path,
                    "text": "",
                    "truncated": false,
                    "binary": false,
                    "error": String(result)
                };
            });
        }
        body.sourceComponent = viewFor(current);
    }

    function kindLabel(e) {
        if (!e)
            return "";
        if (e.dir)
            return "Folder";
        const ext = e.name.lastIndexOf(".") > 0 ? e.name.slice(e.name.lastIndexOf(".") + 1).toUpperCase() : "";
        switch (e.kind) {
        case "image":
            return ext ? ext + " image" : "Image";
        case "video":
            return ext ? ext + " video" : "Video";
        case "audio":
            return ext ? ext + " audio" : "Audio";
        case "pdf":
            return "PDF";
        case "text":
            return ext ? ext + " text" : "Text";
        case "code":
            return ext ? ext + " source" : "Source code";
        case "archive":
            return ext ? ext + " archive" : "Archive";
        case "document":
            return "Document";
        case "spreadsheet":
            return "Spreadsheet";
        case "presentation":
            return "Presentation";
        case "font":
            return "Font";
        case "executable":
            return "Program";
        }
        return ext ? ext + " file" : "File";
    }

    function meta(e) {
        if (!e)
            return "";
        const parts = [kindLabel(e)];
        if (detail !== "")
            parts.push(detail);
        if (e.dir)
            parts.push(e.items === 1 ? "1 item" : (e.items >= 0 ? e.items + " items" : ""));
        else
            parts.push(Files.formatSize(e.size));
        parts.push(Files.formatDate(e.mtime));
        return parts.filter(p => p !== "").join(", ");
    }

    function duration(ms) {
        const s = Math.round(ms / 1000);
        const h = Math.floor(s / 3600);
        const m = Math.floor(s / 60) % 60;
        const pad = v => String(v).padStart(2, "0");
        return h > 0 ? h + ":" + pad(m) + ":" + pad(s % 60) : m + ":" + pad(s % 60);
    }

    anchors.fill: parent
    z: 50
    visible: progress > 0.001
    onVisibleChanged: {
        if (!visible) {
            body.sourceComponent = null;
            current = null;
        }
    }
    onEntryChanged: {
        if (active && entry !== current)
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

    // The host dims under the card; a click on it closes.
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: 0.6 * look.progress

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
        color: Qt.rgba(Theme.ink.r * 0.11, Theme.ink.g * 0.11, Theme.ink.b * 0.11, 1)
        opacity: look.progress
        scale: 0.96 + 0.04 * look.progress
        clip: true

        // Swallows clicks so they never reach the backdrop.
        MouseArea {
            anchors.fill: parent
            onClicked: look.forceActiveFocus()
        }

        Item {
            id: header

            width: parent.width
            height: 60

            FileThumb {
                id: headerGlyph

                x: 18
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26
                entry: look.current
                glyphOnly: true
                tile: false
            }

            Column {
                anchors.left: headerGlyph.right
                anchors.leftMargin: 12
                anchors.right: actions.left
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    width: parent.width
                    text: look.current ? look.current.name : ""
                    elide: Text.ElideMiddle
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }

                Text {
                    width: parent.width
                    text: look.meta(look.current)
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
            }

            Row {
                id: actions

                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                PickButton {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: look.current !== null
                    accent: true
                    text: look.appName !== "" ? "Open in " + look.appName : "Open"
                    onClicked: look.openDefault()
                }

                CircleButton {
                    anchors.verticalCenter: parent.verticalCenter
                    diameter: 34
                    glyph: FileIcons.close
                    label: "Close"
                    onClicked: look.hide()
                }
            }
        }

        Rectangle {
            id: bodyArea

            y: header.height
            width: parent.width
            height: parent.height - header.height - footer.height
            color: Qt.rgba(Theme.ink.r * 0.07, Theme.ink.g * 0.07, Theme.ink.b * 0.07, 1)
            clip: true

            Loader {
                id: body

                anchors.fill: parent
            }
        }

        Row {
            id: footer

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            height: 46
            spacing: 16

            PickHint {
                anchors.verticalCenter: parent.verticalCenter
                keys: ["Space"]
                label: "Close"
            }
            PickHint {
                anchors.verticalCenter: parent.verticalCenter
                visible: look.entries.length > 1
                keys: look.navKeys
                label: "Previous, next"
            }
            PickHint {
                anchors.verticalCenter: parent.verticalCenter
                visible: body.item !== null && body.item.scrollable === true
                keys: ["Page Down"]
                label: "Scroll"
            }
            PickHint {
                anchors.verticalCenter: parent.verticalCenter
                visible: body.item !== null && body.item.toggle !== undefined && body.item.ready === true
                keys: ["K"]
                label: "Pause"
            }
            PickHint {
                anchors.verticalCenter: parent.verticalCenter
                keys: ["Enter"]
                label: "Open"
            }
        }
    }

    // A file without a preview: its picture large, its name and meta.
    // Inline components do not see this file's ids, so the file and its
    // meta come in as properties.
    component GlyphCard: Item {
        id: glyphCard

        property var file: null
        property string meta
        property string note

        Column {
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 420)
            spacing: 10

            FileThumb {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 150
                height: 150
                radius: 22
                entry: glyphCard.file
                size: "x-large"
            }

            Item {
                width: 1
                height: 4
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: glyphCard.file ? glyphCard.file.name : ""
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: 17
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: glyphCard.meta
                wrapMode: Text.WordWrap
                font.family: Theme.font
                font.pixelSize: 13
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                visible: glyphCard.note !== ""
                text: glyphCard.note
                wrapMode: Text.WordWrap
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }
        }
    }

    Component {
        id: folderView

        GlyphCard {
            file: look.current
            meta: look.meta(look.current)
        }
    }

    Component {
        id: otherView

        GlyphCard {
            file: look.current
            meta: look.meta(look.current)
            note: "No preview for this kind of file"
        }
    }

    Component {
        id: imageView

        Item {
            id: imageBody

            readonly property bool animated: look.current.mime === "image/gif" || look.current.mime === "image/webp"
            readonly property Image shown: animated ? animatedImage : stillImage
            readonly property real fit: shown.implicitWidth > 0 ? Math.min(1, (width - 36) / shown.implicitWidth, (height - 36) / shown.implicitHeight) : 1

            Image {
                id: stillImage

                anchors.centerIn: parent
                width: implicitWidth * imageBody.fit
                height: implicitHeight * imageBody.fit
                visible: !imageBody.animated
                source: imageBody.animated ? "" : Files.fileUrl(look.current.path)
                // Decoded at most twice the box, so a camera photo never
                // sits in memory at full size.
                sourceSize: Qt.size(Math.max(1, Math.round(imageBody.width * 2)), Math.max(1, Math.round(imageBody.height * 2)))
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                autoTransform: true
                smooth: true
                mipmap: true
            }

            AnimatedImage {
                id: animatedImage

                anchors.centerIn: parent
                width: implicitWidth * imageBody.fit
                height: implicitHeight * imageBody.fit
                visible: imageBody.animated
                source: imageBody.animated ? Files.fileUrl(look.current.path) : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                playing: look.active
            }

            Loader {
                anchors.fill: parent
                active: imageBody.shown.status === Image.Error

                sourceComponent: GlyphCard {
                    file: look.current
                    meta: look.meta(look.current)
                    note: "This image can't be shown"
                }
            }
        }
    }

    Component {
        id: pdfView

        Item {
            id: pdfBody

            readonly property bool scrollable: pages.contentHeight > pages.height
            readonly property size pageSize: doc.pageCount > 0 ? doc.pagePointSize(0) : Qt.size(595, 842)
            // Two portrait pages side by side when there is room, like a
            // spread; one otherwise.
            readonly property int columns: pageSize.width < pageSize.height && width >= 520 ? 2 : 1

            function scroll(direction) {
                const max = Math.max(0, pages.contentHeight - pages.height);
                pages.contentY = Math.max(0, Math.min(max, pages.contentY + direction * pages.height * 0.9));
            }

            PdfDocument {
                id: doc

                source: Files.fileUrl(look.current.path)
                onPageCountChanged: look.detail = doc.pageCount === 1 ? "1 page" : doc.pageCount + " pages"
            }

            GridView {
                id: pages

                anchors.fill: parent
                anchors.topMargin: 6
                anchors.bottomMargin: 6
                visible: doc.pageCount > 0
                model: doc.pageCount
                cellWidth: width / pdfBody.columns
                cellHeight: Math.round((cellWidth - 24) * pdfBody.pageSize.height / Math.max(1, pdfBody.pageSize.width)) + 24
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                cacheBuffer: cellHeight

                delegate: Item {
                    id: pageCell

                    required property int index

                    width: pages.cellWidth
                    height: pages.cellHeight

                    Rectangle {
                        anchors.centerIn: page
                        width: page.paintedWidth
                        height: page.paintedHeight
                        color: "#ffffff"
                    }

                    PdfPageImage {
                        id: page

                        anchors.fill: parent
                        anchors.margins: 12
                        document: doc
                        currentFrame: pageCell.index
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                        sourceSize.width: Math.round(width * 1.5)
                    }
                }
            }

            Loader {
                anchors.fill: parent
                active: doc.status === PdfDocument.Error

                sourceComponent: GlyphCard {
                    file: look.current
                    meta: look.meta(look.current)
                    note: "This PDF can't be opened"
                }
            }
        }
    }

    Component {
        id: textView

        Item {
            id: textBody

            readonly property bool loaded: look.text.path === look.current.path
            readonly property bool scrollable: flick.contentHeight > flick.height
            readonly property string selectedText: edit.selectedText
            readonly property bool code: look.current.kind === "code"

            function scroll(direction) {
                const max = Math.max(0, flick.contentHeight - flick.height);
                flick.contentY = Math.max(0, Math.min(max, flick.contentY + direction * flick.height * 0.9));
            }

            Flickable {
                id: flick

                anchors.fill: parent
                visible: textBody.loaded && !look.text.binary && look.text.error === ""
                contentWidth: Math.max(width, edit.implicitWidth + 40)
                contentHeight: edit.implicitHeight + notice.height + 36
                boundsBehavior: Flickable.StopAtBounds
                clip: true

                TextEdit {
                    id: edit

                    x: 20
                    y: 16
                    width: textBody.code ? implicitWidth : flick.width - 40
                    text: textBody.loaded ? look.text.text : ""
                    textFormat: TextEdit.PlainText
                    wrapMode: textBody.code ? TextEdit.NoWrap : TextEdit.WrapAtWordBoundaryOrAnywhere
                    readOnly: true
                    selectByMouse: true
                    // Focus stays with Quick Look, so the arrows keep
                    // walking files; Ctrl+C copies the selection anyway.
                    activeFocusOnPress: false
                    persistentSelection: true
                    font.family: "JetBrainsMono Nerd Font Propo"
                    font.pixelSize: 13
                    color: Theme.ink
                    selectionColor: Qt.alpha(Theme.accent, 0.45)
                    selectedTextColor: Theme.ink
                    renderType: Text.NativeRendering
                }

                Text {
                    id: notice

                    x: 20
                    y: edit.y + edit.implicitHeight + 12
                    visible: look.text.truncated === true
                    height: visible ? implicitHeight : 0
                    text: "Showing the first " + Files.formatSize(look.text.text.length) + ". Open the file to see the rest."
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.inkFaint
                    renderType: Text.NativeRendering
                }
            }

            PickSpinner {
                anchors.centerIn: parent
                visible: !textBody.loaded
                size: 22
            }

            Loader {
                anchors.fill: parent
                active: textBody.loaded && (look.text.binary || look.text.error !== "")

                sourceComponent: GlyphCard {
                    file: look.current
                    meta: look.meta(look.current)
                    note: look.text.error !== "" ? look.text.error : "This file is not text"
                }
            }
        }
    }

    Component {
        id: mediaView

        Item {
            id: mediaBody

            readonly property bool ready: media.status === Loader.Ready

            function toggle() {
                if (media.item)
                    media.item.toggle();
            }

            Loader {
                id: media

                anchors.fill: parent
                Component.onCompleted: setSource(Qt.resolvedUrl("QuickLookMedia.qml"), {
                    "source": Files.fileUrl(look.current.path),
                    "audioOnly": look.current.kind === "audio",
                    "entry": look.current
                })
            }

            Connections {
                target: media.item
                ignoreUnknownSignals: true

                function onDurationChanged() {
                    if (media.item.duration > 0)
                        look.detail = look.duration(media.item.duration);
                }
            }

            Loader {
                anchors.fill: parent
                active: media.status === Loader.Error

                sourceComponent: GlyphCard {
                    file: look.current
                    meta: look.meta(look.current)
                    note: (look.current.kind === "audio" ? "Audio" : "Video") + " preview needs QtMultimedia"
                }
            }
        }
    }
}
