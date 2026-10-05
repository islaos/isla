// Scan view: finds eSCL scanners, previews and scans pages, saves them as a PDF or images.
import QtQuick
import qs.apps.files
import qs.apps.files.picker
import qs.apps.files.print
import qs.services.state
import qs.ui

// Scan: fills the Desk's content area. The core finds eSCL scanners on the
// network and drives them directly. Settings on the left; on the right the
// glass: a quick low resolution Preview, then every scanned page of the
// session, saved together as one PDF (or one image per page) into
// `folder`.
Item {
    id: scan

    property string folder: Files.home + "/Documents"

    property var scanners: []
    property bool searching: false
    property string url: ""
    property var caps: null
    property bool loadingCaps: false
    property int resolution: 300
    property string color: "color"
    property string format: "pdf"
    property string name: defaultName()

    // The session collecting pages (0 before the first page) and its pages
    // as {"page", "image"}.
    property int session: 0
    property var pages: []
    // The job in flight and whether it is a preview.
    property int job: 0
    property bool previewing: false
    property string previewImage: ""
    // The page shown large; -1 shows the preview.
    property int shownPage: -1
    property string error: ""
    property var saved: []
    property bool saving: false

    readonly property bool busy: job !== 0 || saving
    readonly property string glass: shownPage >= 0 && shownPage < pages.length ? pages[shownPage].image : previewImage
    readonly property var scanner: scanners.find(s => s.url === url) || null

    signal openFolder(string path)
    signal closed

    function defaultName() {
        return "Scan " + Qt.formatDateTime(new Date(), "yyyy-MM-dd HH.mm");
    }

    function refresh() {
        searching = true;
        error = "";
        Files.request("scanners", {}, (ok, result) => {
            scan.searching = false;
            if (!ok) {
                scan.error = String(result);
                return;
            }
            scan.scanners = result.scanners;
            if (!result.scanners.some(s => s.url === scan.url))
                scan.choose(result.scanners.length > 0 ? result.scanners[0].url : "");
        });
    }

    function choose(address) {
        url = address;
        caps = null;
        if (address === "")
            return;
        loadingCaps = true;
        Files.request("scannerCaps", {
            "url": address
        }, (ok, result) => {
            if (scan.url !== address)
                return;
            scan.loadingCaps = false;
            if (!ok) {
                scan.error = String(result);
                return;
            }
            scan.caps = result;
            const resolutions = result.resolutions || [];
            if (!resolutions.includes(scan.resolution) && resolutions.length > 0)
                scan.resolution = resolutions.reduce((best, r) => Math.abs(r - 300) < Math.abs(best - 300) ? r : best, resolutions[0]);
            const colors = result.colors || [];
            if (!colors.includes(scan.color) && colors.length > 0)
                scan.color = colors[0];
        });
    }

    function start(preview) {
        if (busy || url === "")
            return;
        error = "";
        saved = [];
        previewing = preview;
        job = -1;
        Files.request("scan", {
            "url": url,
            "preview": preview,
            "resolution": preview ? 75 : resolution,
            "color": preview ? "color" : color,
            "session": preview ? 0 : session
        }, (ok, result) => {
            if (!ok) {
                scan.job = 0;
                scan.error = String(result);
                return;
            }
            scan.job = result.job;
            if (!preview)
                scan.session = result.session;
        });
    }

    function save() {
        if (busy || pages.length === 0)
            return;
        saving = true;
        error = "";
        Files.request("scanFinish", {
            "session": session,
            "dir": folder,
            "name": name.trim() || defaultName(),
            "format": format
        }, (ok, result) => {
            scan.saving = false;
            if (!ok) {
                scan.error = String(result);
                return;
            }
            scan.saved = result.paths;
            scan.reset();
        });
    }

    function discard() {
        if (session !== 0)
            Files.request("scanDiscard", {
                "session": session
            });
        reset();
        saved = [];
    }

    // A fresh session; the preview stays on the glass.
    function reset() {
        session = 0;
        pages = [];
        shownPage = -1;
        name = defaultName();
    }

    function close() {
        if (session !== 0)
            discard();
        closed();
    }

    function handleKey(event) {
        if (event.key === Qt.Key_Escape) {
            close();
            return true;
        }
        return false;
    }

    Component.onCompleted: refresh()
    Component.onDestruction: {
        if (session !== 0)
            Files.request("scanDiscard", {
                "session": session
            });
    }

    Keys.onPressed: event => {
        event.accepted = scan.handleKey(event);
    }

    Connections {
        target: Files

        function onScanJob(event) {
            if (event.job !== scan.job)
                return;
            if (event.state === "scanning")
                return;
            scan.job = 0;
            if (event.state === "failed") {
                scan.error = event.error || "The scan failed";
                return;
            }
            if (scan.previewing) {
                scan.previewImage = event.image;
                scan.shownPage = -1;
            } else {
                scan.pages = scan.pages.concat([{
                        "page": event.page,
                        "image": event.image
                    }]);
                scan.shownPage = scan.pages.length - 1;
            }
        }
    }

    Item {
        id: settings

        x: 20
        y: 16
        width: Math.min(320, Math.round(scan.width * 0.36))
        height: parent.height - 32

        Item {
            id: titleRow

            width: parent.width
            height: 40

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Scan"
                font.family: Theme.font
                font.pixelSize: 19
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                CircleButton {
                    diameter: 32
                    glyph: FileIcons.refresh
                    label: "Look for scanners again"
                    onClicked: scan.refresh()
                }
                CircleButton {
                    diameter: 32
                    glyph: FileIcons.close
                    label: "Close"
                    onClicked: scan.close()
                }
            }
        }

        Flickable {
            y: titleRow.height + 10
            width: parent.width
            height: parent.height - y - actions.height - 12
            contentHeight: form.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: form

                width: parent.width
                spacing: 14

                Label {
                    text: "Scanner"
                }

                Column {
                    width: parent.width
                    spacing: 4

                    Repeater {
                        model: scan.scanners

                        Rectangle {
                            id: scannerRow

                            required property var modelData
                            readonly property bool chosen: modelData.url === scan.url

                            width: parent.width
                            height: 50
                            radius: 14
                            color: chosen ? Theme.fillHover : (rowMouse.containsMouse ? Theme.fill : "transparent")
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: modelData.name
                            Accessible.checked: chosen

                            Glyph {
                                id: scannerGlyph

                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: FileIcons.scan
                                size: 20
                                color: scannerRow.chosen ? Theme.accent : Theme.inkDim
                            }

                            Column {
                                anchors.left: scannerGlyph.right
                                anchors.leftMargin: 12
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: scannerRow.modelData.name
                                    font.family: Theme.font
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    color: Theme.ink
                                    renderType: Text.NativeRendering
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    visible: text !== ""
                                    text: scannerRow.modelData.model && scannerRow.modelData.model !== scannerRow.modelData.name ? scannerRow.modelData.model : ""
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: Theme.inkDim
                                    renderType: Text.NativeRendering
                                }
                            }

                            MouseArea {
                                id: rowMouse

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: scan.choose(scannerRow.modelData.url)
                            }
                        }
                    }

                    Row {
                        visible: scan.searching || scan.scanners.length === 0
                        height: 40
                        spacing: 10

                        PickSpinner {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: scan.searching
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: scan.searching ? "Looking for scanners" : "No scanner found on the network"
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.inkDim
                            renderType: Text.NativeRendering
                        }
                    }
                }

                Column {
                    width: parent.width
                    spacing: 14
                    visible: scan.caps !== null
                    enabled: !scan.busy

                    Label {
                        text: "Resolution (dpi)"
                    }
                    PrintSegmented {
                        // The usual steps only; a scanner listing every
                        // step would not fit the column.
                        options: scan.caps ? (scan.caps.resolutions || []).filter(r => [100, 150, 200, 300, 600].includes(r) || r === scan.resolution).slice(-5).map(r => ({
                                    "value": r,
                                    "label": String(r)
                                })) : []
                        value: scan.resolution
                        onPicked: value => scan.resolution = value
                    }

                    Label {
                        text: "Color"
                    }
                    PrintSegmented {
                        options: scan.caps ? (scan.caps.colors || []).map(c => ({
                                    "value": c,
                                    "label": ({
                                            "color": "Color",
                                            "gray": "Gray",
                                            "bw": "Black and white"
                                        })[c] || c
                                })) : []
                        value: scan.color
                        onPicked: value => scan.color = value
                    }

                    Label {
                        text: "Save as"
                    }
                    PrintSegmented {
                        options: [
                            {
                                "value": "pdf",
                                "label": "PDF"
                            },
                            {
                                "value": "jpeg",
                                "label": "JPEG"
                            },
                            {
                                "value": "png",
                                "label": "PNG"
                            }
                        ]
                        value: scan.format
                        onPicked: value => scan.format = value
                    }

                    Label {
                        text: "Name"
                    }
                    Rectangle {
                        width: parent.width
                        height: 34
                        radius: 17
                        color: Theme.fill
                        border.width: nameInput.activeFocus ? 1 : 0
                        border.color: Theme.inkFaint

                        TextInput {
                            id: nameInput

                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            verticalAlignment: TextInput.AlignVCenter
                            text: scan.name
                            onTextEdited: scan.name = text
                            clip: true
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.ink
                            selectionColor: Qt.alpha(Theme.accent, 0.45)
                            selectedTextColor: Theme.ink
                            renderType: Text.NativeRendering
                            Keys.onEscapePressed: scan.forceActiveFocus()
                        }
                    }

                    Label {
                        text: "Into"
                    }
                    Row {
                        width: parent.width
                        spacing: 8

                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            text: FileIcons.kinds.folder
                            color: FileIcons.tints.folder
                            size: 17
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 25
                            elide: Text.ElideMiddle
                            text: Files.tilde(scan.folder)
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: Theme.ink
                            renderType: Text.NativeRendering
                        }
                    }
                }
            }
        }

        Row {
            id: actions

            anchors.bottom: parent.bottom
            spacing: 10

            PickButton {
                size: 38
                text: "Preview"
                enabled: scan.caps !== null && !scan.busy
                onClicked: scan.start(true)
            }
            PickButton {
                size: 38
                accent: true
                glyph: FileIcons.scan
                text: scan.pages.length > 0 ? "Scan page " + (scan.pages.length + 1) : "Scan"
                enabled: scan.caps !== null && !scan.busy
                onClicked: scan.start(false)
            }
        }
    }

    Item {
        id: stage

        anchors.left: settings.right
        anchors.leftMargin: 20
        anchors.right: parent.right
        anchors.rightMargin: 20
        y: 16
        height: parent.height - 32

        Rectangle {
            id: glassArea

            width: parent.width
            height: parent.height - tray.height - 12
            radius: 18
            color: Theme.fill
            clip: true

            Image {
                id: glassImage

                anchors.fill: parent
                anchors.margins: 18
                source: scan.glass !== "" ? "file://" + scan.glass : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
                mipmap: true
                // The cached file of a new scan keeps its name; never show
                // a stale decode.
                cache: false
            }

            Column {
                anchors.centerIn: parent
                width: parent.width - 48
                spacing: 10
                visible: scan.glass === "" && !scan.busy

                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: FileIcons.scan
                    size: 54
                    color: Theme.inkFaint
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: scan.url === "" ? "Pick a scanner" : "Put the page on the glass, then Preview to see it or Scan to keep it"
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
            }

            // Busy: dims the glass with what is happening.
            Rectangle {
                anchors.fill: parent
                visible: scan.busy
                color: Qt.alpha("#000000", scan.glass !== "" ? 0.55 : 0)

                Column {
                    anchors.centerIn: parent
                    spacing: 12

                    PickSpinner {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 30
                        color: Theme.ink
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: scan.saving ? "Saving" : (scan.previewing ? "Previewing" : "Scanning page " + (scan.pages.length + 1))
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Font.Bold
                        color: Theme.ink
                        renderType: Text.NativeRendering
                    }
                }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.margins: 12
                visible: scan.glass !== "" && !scan.busy
                width: glassLabel.implicitWidth + 18
                height: 24
                radius: 12
                color: Qt.alpha("#000000", 0.6)

                Text {
                    id: glassLabel

                    anchors.centerIn: parent
                    text: scan.shownPage >= 0 ? "Page " + (scan.shownPage + 1) : "Preview"
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }
            }
        }

        Item {
            id: tray

            anchors.bottom: parent.bottom
            width: parent.width
            height: 96

            // The session's pages; a click shows one large.
            ListView {
                id: pageStrip

                anchors.left: parent.left
                anchors.right: trayActions.left
                anchors.rightMargin: 14
                height: parent.height
                orientation: ListView.Horizontal
                spacing: 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: scan.pages
                visible: scan.pages.length > 0

                delegate: Rectangle {
                    id: pageTile

                    required property var modelData
                    required property int index

                    width: 70
                    height: 92
                    radius: 10
                    color: Theme.fill
                    border.width: index === scan.shownPage ? 2 : 0
                    border.color: Theme.accent

                    Image {
                        anchors.fill: parent
                        anchors.margins: 5
                        source: "file://" + pageTile.modelData.image
                        sourceSize.height: 180
                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: 4
                        width: 20
                        height: 18
                        radius: 6
                        color: Qt.alpha("#000000", 0.65)

                        Text {
                            anchors.centerIn: parent
                            text: pageTile.index + 1
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            color: Theme.ink
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: scan.shownPage = pageTile.index
                    }
                }
            }

            // Saved: where it went, and a way there.
            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: scan.pages.length === 0 && (scan.saved.length > 0 || scan.error !== "")
                width: parent.width - trayActions.width - 14
                spacing: 12

                Glyph {
                    id: savedGlyph

                    anchors.verticalCenter: parent.verticalCenter
                    text: scan.error !== "" ? FileIcons.info : FileIcons.check
                    color: scan.error !== "" ? Theme.danger : Theme.accent
                    size: 22
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - savedGlyph.width - openButton.width - 24
                    wrapMode: Text.WordWrap
                    maximumLineCount: 3
                    elide: Text.ElideMiddle
                    text: scan.error !== "" ? scan.error : (scan.saved.length === 1 ? "Saved " + Files.tilde(scan.saved[0]) : "Saved " + scan.saved.length + " pages into " + Files.tilde(scan.folder))
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: scan.error !== "" ? Theme.danger : Theme.ink
                    renderType: Text.NativeRendering
                }
                PickButton {
                    id: openButton

                    anchors.verticalCenter: parent.verticalCenter
                    visible: scan.error === "" && scan.saved.length > 0
                    size: 32
                    glyph: FileIcons.folderOpen
                    text: "Open folder"
                    onClicked: scan.openFolder(Files.parentOf(scan.saved[0]))
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: scan.pages.length > 0 && scan.error !== ""
                anchors.right: trayActions.left
                anchors.rightMargin: 14
                text: scan.error
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.danger
                renderType: Text.NativeRendering
            }

            Row {
                id: trayActions

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                PickButton {
                    size: 38
                    text: "Discard"
                    visible: scan.pages.length > 0
                    enabled: !scan.busy
                    onClicked: scan.discard()
                }
                PickButton {
                    size: 38
                    accent: true
                    text: scan.pages.length > 1 && scan.format === "pdf" ? "Save " + scan.pages.length + " pages" : "Save"
                    visible: scan.pages.length > 0
                    enabled: !scan.busy
                    onClicked: scan.save()
                }
            }
        }
    }

    component Label: Text {
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
        color: Theme.inkFaint
        renderType: Text.NativeRendering
    }
}
