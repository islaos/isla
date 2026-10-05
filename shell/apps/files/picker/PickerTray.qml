// The WhatsApp file picker tray: place chips, a strip of recent tiles, numbered picks and Attach.
import QtQuick
import qs.apps.files
import qs.apps.files.quicklook
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// The WhatsApp file picker (mock concept 4, Tray): what fills the second
// body under the pill while the page waits for files. Place chips on top
// (the shelf first when it holds something the page takes), one strip of
// big square tiles sorted newest first, numbered picks in the order they
// were made, Quick Look over `previewHost`, and Attach.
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
    readonly property bool previewing: look.open

    // The chip the strip shows ("shelf", "recent:" or a folder) and the
    // folders entered from it.
    property string place: ""
    property var stack: []
    readonly property string folder: stack.length > 0 ? stack[stack.length - 1] : place
    property var raw: []
    property bool loading: false
    property string error: ""
    // Off: only files the page takes (and folders); on: everything.
    property bool showAll: false
    // Picked entries, in pick order.
    property var selected: []
    property int cursor: 0

    // The request's accepted types, kept after it is answered so the strip
    // does not change while the tray tucks away.
    property var types: []
    readonly property bool filtering: types.length > 0 && !showAll
    readonly property var shelfMatches: Files.shelf.filter(e => !e.dir && matches(e))
    readonly property var entries: arrange(raw.filter(e => e.dir || !filtering || matches(e)))
    readonly property var chips: {
        const list = [];
        if (shelfMatches.length > 0)
            list.push({
                "key": "shelf",
                "label": "Shelf"
            });
        list.push({
            "key": "recent:",
            "label": "Recent"
        });
        for (const icon of ["pictures", "screenshots", "videos", "downloads", "documents", "home"]) {
            const found = Files.places.find(p => p.icon === icon && p.path !== "");
            if (found)
                list.push({
                    "key": found.path,
                    "label": icon === "home" ? "Home" : found.name
                });
        }
        return list;
    }
    readonly property string typesLabel: {
        const set = new Set(types);
        const images = set.has("image/*");
        const videos = set.has("video/*");
        if (types.length === 0)
            return "All files";
        if (images && videos && set.size === 2)
            return "Photos and videos";
        if (images && set.size === 1)
            return "Photos";
        if (videos && set.size === 1)
            return "Videos";
        if (set.has("audio/*") && set.size === 1)
            return "Audio";
        return "Supported files";
    }

    signal answered(var paths)

    // Does `entry` match one of the page's accepted types (MIME globs like
    // image/*, exact MIME types, .ext suffixes)?
    function matches(entry) {
        if (types.length === 0)
            return true;
        const mime = (entry.mime || "").toLowerCase();
        const name = entry.name.toLowerCase();
        for (const type of types) {
            if (type.startsWith(".")) {
                if (name.endsWith(type))
                    return true;
            } else if (type.endsWith("/*")) {
                if (mime.startsWith(type.slice(0, -1)))
                    return true;
            } else if (mime === type) {
                return true;
            }
        }
        return false;
    }

    // Files newest first (recents by last use, the shelf as collected),
    // folders after them.
    function arrange(list) {
        const files = list.filter(e => !e.dir);
        const dirs = list.filter(e => e.dir);
        if (folder !== "shelf") {
            const key = e => e.used || e.mtime || 0;
            files.sort((a, b) => key(b) - key(a));
            dirs.sort((a, b) => key(b) - key(a));
        }
        return files.concat(dirs);
    }

    function orderOf(path) {
        for (let i = 0; i < selected.length; i++)
            if (selected[i].path === path)
                return i + 1;
        return 0;
    }

    // A new request: fresh picks, the filter on, and the first place with
    // something to take: the shelf, else recent files, else Pictures.
    function begin() {
        look.hide();
        types = request.acceptedMimeTypes ? Array.from(request.acceptedMimeTypes).map(t => String(t).trim().toLowerCase()).filter(t => t !== "" && t !== "*" && t !== "*/*") : [];
        selected = [];
        showAll = false;
        stack = [];
        cursor = 0;
        error = "";
        if (shelfMatches.length > 0) {
            go("shelf");
            return;
        }
        place = "recent:";
        raw = [];
        loading = true;
        const asked = request;
        Files.request("recents", {
            "limit": 200
        }, (ok, result) => {
            if (tray.request !== asked || tray.folder !== "recent:")
                return;
            tray.loading = false;
            if (ok && result.entries.some(e => !e.dir && tray.matches(e))) {
                tray.raw = result.entries;
                return;
            }
            const pictures = Files.places.find(p => p.icon === "pictures" && p.path !== "");
            tray.go(pictures ? pictures.path : Files.home);
        });
    }

    function go(key) {
        place = key;
        stack = [];
        load();
    }

    function enter(entry) {
        stack = stack.concat([entry.path]);
        load();
    }

    function back() {
        if (stack.length === 0)
            return false;
        const left = folder;
        stack = stack.slice(0, -1);
        load(left);
        return true;
    }

    // Lists `folder`; `focusPath` puts the cursor back on the folder just
    // left.
    function load(focusPath) {
        const target = folder;
        cursor = 0;
        error = "";
        if (target === "shelf") {
            raw = Files.shelf;
            loading = false;
            return;
        }
        raw = [];
        loading = true;
        const done = (ok, result) => {
            if (tray.folder !== target)
                return;
            tray.loading = false;
            tray.raw = ok ? result.entries : [];
            tray.error = ok ? "" : String(result);
            if (focusPath)
                tray.cursor = Math.max(0, tray.entries.findIndex(e => e.path === focusPath));
            strip.positionViewAtIndex(tray.cursor, ListView.Contain);
        };
        if (target === "recent:")
            Files.request("recents", {
                "limit": 200
            }, done);
        else
            Files.request("list", {
                "path": target,
                "hidden": false
            }, done);
    }

    function toggle(entry) {
        if (!entry || entry.dir)
            return;
        const at = orderOf(entry.path);
        if (at > 0)
            selected = selected.filter(e => e.path !== entry.path);
        else
            selected = multiple ? selected.concat([entry]) : [entry];
    }

    function moveTo(at) {
        if (entries.length === 0)
            return;
        cursor = Math.max(0, Math.min(entries.length - 1, at));
        strip.positionViewAtIndex(cursor, ListView.Contain);
    }

    function preview(at) {
        if (entries.length === 0)
            return;
        moveTo(at);
        look.show(entries, cursor);
    }

    function nextPlace(step) {
        if (chips.length === 0)
            return;
        const at = chips.findIndex(c => c.key === place);
        go(chips[(at + step + chips.length) % chips.length].key);
    }

    // Enter: the picks; with none, the file under the cursor, or into the
    // folder under it.
    function attach() {
        if (selected.length > 0) {
            answered(selected.map(e => e.path));
            return;
        }
        const entry = entries[cursor];
        if (!entry)
            return;
        if (entry.dir)
            enter(entry);
        else
            answered([entry.path]);
    }

    function cancel() {
        look.hide();
        answered(null);
    }

    function handleKey(event) {
        if (look.open)
            return look.handleKey(event);
        const shift = event.modifiers & Qt.ShiftModifier;
        const ctrl = event.modifiers & Qt.ControlModifier;
        const entry = entries[cursor];
        switch (event.key) {
        case Qt.Key_Escape:
            cancel();
            return true;
        case Qt.Key_Left:
            moveTo(cursor - 1);
            return true;
        case Qt.Key_Right:
            moveTo(cursor + 1);
            return true;
        case Qt.Key_Home:
            moveTo(0);
            return true;
        case Qt.Key_End:
            moveTo(entries.length - 1);
            return true;
        case Qt.Key_Space:
            if (shift)
                preview(cursor);
            else if (entry && entry.dir)
                enter(entry);
            else
                toggle(entry);
            return true;
        case Qt.Key_P:
            preview(cursor);
            return true;
        case Qt.Key_Up:
        case Qt.Key_Backspace:
            back();
            return true;
        case Qt.Key_Down:
            if (entry && entry.dir)
                enter(entry);
            return true;
        case Qt.Key_Tab:
            nextPlace(1);
            return true;
        case Qt.Key_Backtab:
            nextPlace(-1);
            return true;
        case Qt.Key_F:
            if (types.length > 0)
                showAll = !showAll;
            return true;
        case Qt.Key_A:
            if (ctrl && multiple) {
                selected = entries.filter(e => !e.dir);
                return true;
            }
            return false;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            attach();
            return true;
        }
        return false;
    }

    onRequestChanged: {
        if (request !== null)
            begin();
    }
    onEntriesChanged: {
        if (cursor >= entries.length)
            cursor = Math.max(0, entries.length - 1);
    }

    Keys.onPressed: event => {
        event.accepted = tray.handleKey(event);
    }

    // The shelf changes under the picker (a file added from the Desk).
    Connections {
        target: Files

        function onShelfChanged() {
            if (tray.folder === "shelf")
                tray.raw = Files.shelf;
        }
    }

    // A click anywhere on the tray brings the keyboard back from the page.
    MouseArea {
        anchors.fill: parent
        onPressed: mouse => {
            tray.forceActiveFocus();
            mouse.accepted = false;
        }
    }

    Item {
        id: top

        x: Math.round(20 * tray.factor)
        width: parent.width - x - Math.round(12 * tray.factor)
        height: Math.round(54 * tray.factor)

        Text {
            id: title

            anchors.verticalCenter: parent.verticalCenter
            text: "Attach"
            font.family: Theme.font
            font.pixelSize: Math.round(14.5 * tray.factor)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Text.NativeRendering
        }

        // Inside a folder entered from a chip: its name, a click goes back.
        PickChip {
            id: crumb

            anchors.left: title.right
            anchors.leftMargin: Math.round(12 * tray.factor)
            anchors.verticalCenter: parent.verticalCenter
            visible: tray.stack.length > 0
            size: Math.round(28 * tray.factor)
            on: true
            glyph: FileIcons.back
            text: Files.baseName(tray.folder)
            onClicked: tray.back()
        }

        ListView {
            id: chipRow

            anchors.left: crumb.visible ? crumb.right : title.right
            anchors.leftMargin: Math.round((crumb.visible ? 6 : 10) * tray.factor)
            anchors.right: filter.left
            anchors.rightMargin: Math.round(8 * tray.factor)
            anchors.verticalCenter: parent.verticalCenter
            height: Math.round(28 * tray.factor)
            orientation: ListView.Horizontal
            spacing: Math.round(2 * tray.factor)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: tray.chips

            delegate: PickChip {
                required property var modelData

                size: Math.round(28 * tray.factor)
                text: modelData.label
                on: tray.place === modelData.key && tray.stack.length === 0
                outline: tray.place === modelData.key && tray.stack.length > 0
                onClicked: tray.go(modelData.key)
            }
        }

        PickChip {
            id: filter

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            size: Math.round(30 * tray.factor)
            glyph: FileIcons.filter
            text: tray.filtering ? tray.typesLabel : "All files"
            tinted: tray.filtering
            outline: !tray.filtering
            enabled: tray.types.length > 0
            onClicked: {
                tray.showAll = !tray.showAll;
                tray.forceActiveFocus();
            }
        }
    }

    ListView {
        id: strip

        readonly property real tile: Math.round(124 * tray.factor)

        y: top.height + Math.round(2 * tray.factor)
        width: parent.width
        height: tile
        leftMargin: Math.round(20 * tray.factor)
        rightMargin: Math.round(20 * tray.factor)
        orientation: ListView.Horizontal
        spacing: Math.round(8 * tray.factor)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        cacheBuffer: tile * 4
        model: tray.entries
        highlightFollowsCurrentItem: false

        // Wheel scrolls the strip sideways.
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse
            onWheel: event => {
                const least = strip.originX - strip.leftMargin;
                const most = Math.max(least, strip.originX + strip.contentWidth + strip.rightMargin - strip.width);
                strip.contentX = Math.max(least, Math.min(most, strip.contentX - event.angleDelta.y - event.angleDelta.x));
            }
        }

        delegate: Item {
            id: cell

            required property var modelData
            required property int index
            readonly property int order: tray.orderOf(modelData.path)
            readonly property bool media: modelData.kind === "image" || modelData.kind === "video" || modelData.kind === "pdf"
            readonly property bool isCursor: index === tray.cursor
            readonly property real r: Math.round(14 * tray.factor)

            width: strip.tile
            height: strip.tile
            scale: mouse.pressed ? 0.97 : 1

            Behavior on scale {
                NumberAnimation {
                    duration: 120
                }
            }

            FileThumb {
                id: thumb

                anchors.fill: parent
                entry: cell.modelData
                size: "x-large"
                radius: cell.r
                glyphOnly: !cell.media
                visible: hasImage
            }

            // No picture: the kind's glyph with the name under it.
            Rectangle {
                anchors.fill: parent
                visible: !thumb.hasImage
                radius: cell.r
                color: mouse.containsMouse ? Theme.fillHover : Theme.fill

                Glyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(parent.height * 0.18)
                    text: cell.modelData.dir ? FileIcons.kinds.folder : FileIcons.kind(cell.modelData)
                    color: FileIcons.tint(cell.modelData)
                    size: Math.round(parent.height * 0.34)
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: Math.round(8 * tray.factor)
                    horizontalAlignment: Text.AlignHCenter
                    text: cell.modelData.name
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    font.family: Theme.font
                    font.pixelSize: Math.round(11.5 * tray.factor)
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
            }

            // Videos say so in a corner.
            Rectangle {
                visible: cell.modelData.kind === "video" && thumb.hasImage
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Math.round(6 * tray.factor)
                width: Math.round(22 * tray.factor)
                height: width
                radius: Math.round(7 * tray.factor)
                color: Qt.alpha("#000000", 0.6)

                Glyph {
                    anchors.centerIn: parent
                    text: FileIcons.play
                    size: Math.round(13 * tray.factor)
                }
            }

            // Picked: an accent ring. Under the keyboard cursor: an ink one.
            Rectangle {
                anchors.fill: parent
                radius: cell.r
                color: "transparent"
                border.width: cell.order > 0 ? Math.round(3 * tray.factor) : 2
                border.color: cell.order > 0 ? Theme.accent : Qt.alpha(Theme.ink, 0.85)
                visible: cell.order > 0 || (cell.isCursor && tray.activeFocus)
            }

            // The pick number, or an empty ring to click.
            Rectangle {
                visible: !cell.modelData.dir
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Math.round(7 * tray.factor)
                width: Math.round(22 * tray.factor)
                height: width
                radius: width / 2
                color: cell.order > 0 ? Theme.accent : Qt.alpha("#000000", 0.3)
                border.width: cell.order > 0 ? Math.max(1, Math.round(2 * tray.factor)) : Math.max(1, Math.round(1.5 * tray.factor))
                border.color: cell.order > 0 ? "#000000" : Qt.alpha(Theme.ink, 0.85)
                opacity: cell.order > 0 || mouse.containsMouse || cell.isCursor || cell.media ? 1 : 0

                Text {
                    anchors.centerIn: parent
                    visible: cell.order > 0
                    text: cell.order
                    font.family: Theme.font
                    font.pixelSize: Math.round(12 * tray.factor)
                    font.weight: Font.Bold
                    color: Theme.onAccent
                    renderType: Text.NativeRendering
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: 120
                    }
                }
            }

            MouseArea {
                id: mouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                onClicked: mouse => {
                    tray.forceActiveFocus();
                    tray.cursor = cell.index;
                    if (mouse.button === Qt.MiddleButton)
                        tray.preview(cell.index);
                    else if (cell.modelData.dir)
                        tray.enter(cell.modelData);
                    else
                        tray.toggle(cell.modelData);
                }
            }
        }
    }

    // Loading, empty and failed folders.
    Item {
        anchors.fill: strip

        PickSpinner {
            anchors.centerIn: parent
            visible: tray.loading
            size: Math.round(22 * tray.factor)
        }

        Text {
            anchors.centerIn: parent
            visible: !tray.loading && tray.entries.length === 0
            text: tray.error !== "" ? tray.error : (tray.filtering && tray.raw.length > 0 ? "No " + tray.typesLabel.toLowerCase() + " here. F shows every file." : "Nothing here")
            font.family: Theme.font
            font.pixelSize: Math.round(13 * tray.factor)
            color: Theme.inkFaint
            renderType: Text.NativeRendering
        }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Math.round(20 * tray.factor)
        anchors.verticalCenter: footRight.verticalCenter
        spacing: Math.round(14 * tray.factor)

        PickHint {
            factor: tray.factor
            keys: ["Left", "Right"]
            label: "Move"
        }
        PickHint {
            factor: tray.factor
            keys: ["Space"]
            label: "Select"
        }
        PickHint {
            factor: tray.factor
            keys: ["P"]
            label: "Preview"
        }
        PickHint {
            factor: tray.factor
            keys: ["Up"]
            label: "Back"
            visible: tray.stack.length > 0
        }
        PickHint {
            factor: tray.factor
            keys: ["Tab"]
            label: "Places"
            visible: tray.stack.length === 0
        }
    }

    Row {
        id: footRight

        anchors.right: parent.right
        anchors.rightMargin: Math.round(12 * tray.factor)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(12 * tray.factor)
        spacing: Math.round(14 * tray.factor)

        PickHint {
            anchors.verticalCenter: parent.verticalCenter
            factor: tray.factor
            keys: ["Esc"]
            label: "Cancel"
        }

        PickButton {
            id: attachButton

            size: Math.round(40 * tray.factor)
            accent: true
            glyph: FileIcons.attach
            text: tray.selected.length > 0 ? "Attach " + tray.selected.length : "Attach"
            enabled: tray.selected.length > 0 || (tray.entries[tray.cursor] !== undefined && !tray.entries[tray.cursor].dir)
            onClicked: tray.attach()
        }
    }

    QuickLook {
        id: look

        parent: tray.previewHost || tray
        navKeys: ["Left", "Right"]
        onMoved: at => tray.moveTo(at)
        onClosed: tray.forceActiveFocus()
    }
}
