// Find in the Desk: recent files, streamed name and content search, and path completion.
import QtQuick
import qs.apps.files
import qs.apps.files.widgets
import qs.services.state
import qs.ui

// Find (concept 2) in the Desk's content area. An empty query lists recent
// files; typing searches names (and, with "Inside files", contents) from
// the current folder or the whole home, streaming hits grouped as Best
// match, Folders, Files and Inside files. A query starting with / or ~ is a
// path: the core completes it and Enter or Tab goes there. Up and Down move
// through the hits; once moved, Space previews and Ctrl+C copies the path,
// as the field no longer needs those keys.
Item {
    id: panel

    required property var desk

    property string query: ""
    // "folder" searches from the folder on the desk, "home" from home.
    property string scope: "folder"
    property bool content: false
    property int search: 0
    property bool done: true
    property var hits: []
    property var recents: []
    property var completions: []
    property string completionDir: ""
    property int selected: 0
    // Set by Up/Down: the keyboard is in the list rather than the query.
    property bool inList: false

    readonly property bool pathMode: query.startsWith("/") || query.startsWith("~")
    readonly property string root: scope === "home" || desk.folder.isVirtual || desk.folder.path === "" ? Files.home : desk.folder.path
    readonly property string scopeName: root === Files.home ? "Home" : Files.baseName(root)
    readonly property bool wide: width > 720

    // Hits in display order and the rows that show them (with group
    // headers); both rebuilt per batch, a few hundred at most.
    readonly property var ordered: {
        if (pathMode)
            return completions;
        if (query.trim() === "")
            return recents;
        const names = hits.filter(h => h.lineNo === undefined);
        const inside = hits.filter(h => h.lineNo !== undefined);
        names.sort((a, b) => b.score - a.score);
        const best = names.length ? [names[0]] : [];
        const rest = names.slice(1);
        return best.concat(rest.filter(h => h.dir), rest.filter(h => !h.dir), inside);
    }
    readonly property var rows: {
        const list = [];
        const add = title => list.push({
                "header": title
            });
        if (pathMode) {
            if (completions.length)
                add("In " + Files.tilde(completionDir));
        } else if (query.trim() === "") {
            if (recents.length)
                add("Recent");
        }
        let group = "";
        ordered.forEach((hit, i) => {
            if (!pathMode && query.trim() !== "") {
                const g = i === 0 && hit.lineNo === undefined ? "Best match" : (hit.lineNo !== undefined ? "Inside files" : (hit.dir ? "Folders" : "Files"));
                if (g !== group) {
                    add(g);
                    group = g;
                }
            }
            list.push({
                "hit": hit,
                "n": i
            });
        });
        return list;
    }
    readonly property var current: ordered.length ? ordered[Math.min(selected, ordered.length - 1)] : null

    function begin(text) {
        field.text = text;
        field.forceActiveFocus();
        field.cursorPosition = field.text.length;
        run();
    }

    function focusField() {
        field.forceActiveFocus();
    }

    function stop() {
        if (search > 0 && !done)
            Files.request("cancelSearch", {
                "search": search
            });
        search = 0;
        done = true;
    }

    function run() {
        query = field.text;
        selected = 0;
        inList = false;
        stop();
        if (pathMode) {
            Files.request("complete", {
                "prefix": query
            }, (ok, result) => {
                if (ok && panel.query === field.text) {
                    panel.completions = result.matches;
                    panel.completionDir = result.dir;
                }
            });
        } else if (query.trim() === "") {
            Files.request("recents", {
                "limit": 50
            }, (ok, result) => {
                if (ok)
                    panel.recents = result.entries;
            });
        } else {
            hits = [];
            done = false;
            const asked = query;
            Files.request("search", {
                "query": asked,
                "root": root,
                "content": content,
                "hidden": IslaState.filesHidden,
                "limit": 200
            }, (ok, result) => {
                if (!ok || asked !== panel.query) {
                    if (ok)
                        Files.request("cancelSearch", {
                            "search": result.search
                        });
                    return;
                }
                panel.search = result.search;
            });
        }
    }

    function move(delta) {
        if (ordered.length === 0)
            return;
        selected = Math.max(0, Math.min(ordered.length - 1, selected + delta));
        inList = true;
        for (let i = 0; i < rows.length; i++)
            if (rows[i].n === selected)
                list.positionViewAtIndex(i, ListView.Contain);
    }

    function expand(text) {
        let path = text.trim();
        if (path === "~" || path.startsWith("~/"))
            path = Files.home + path.slice(1);
        if (path.length > 1 && path.endsWith("/"))
            path = path.slice(0, -1);
        return path;
    }

    function completePath() {
        const hit = current;
        if (hit) {
            field.text = Files.tilde(hit.path) + (hit.dir ? "/" : "");
            field.cursorPosition = field.text.length;
            run();
        }
    }

    function activate(hit, reveal) {
        if (!hit)
            return;
        if (reveal)
            desk.showInFolder(hit.path);
        else if (hit.dir)
            desk.navigate(hit.path);
        else
            desk.openPaths([hit.path]);
    }

    function accept(reveal) {
        if (pathMode && !inList) {
            const path = expand(field.text);
            if (current && current.dir && current.path.startsWith(path))
                desk.navigate(current.path);
            else
                desk.navigate(path);
            return;
        }
        activate(current, reveal);
    }

    function marked(name, ranges) {
        const chars = Array.from(name);
        const spans = (ranges || []).slice().sort((a, b) => a[0] - b[0]);
        let out = "";
        let at = 0;
        for (const span of spans) {
            const start = Math.max(at, span[0]);
            const end = Math.min(chars.length, span[1]);
            if (end <= start)
                continue;
            out += escapeHtml(chars.slice(at, start).join(""));
            out += "<font color='" + Theme.accent + "'>" + escapeHtml(chars.slice(start, end).join("")) + "</font>";
            at = end;
        }
        return out + escapeHtml(chars.slice(at).join(""));
    }

    // The matched line of a content hit with the query lit.
    function markedLine(line) {
        const at = line.toLowerCase().indexOf(query.trim().toLowerCase());
        if (at < 0)
            return escapeHtml(line);
        const end = at + query.trim().length;
        const from = Math.max(0, at - 24);
        return (from > 0 ? "\u2026" : "") + escapeHtml(line.slice(from, at)) + "<font color='" + Theme.accent + "'>" + escapeHtml(line.slice(at, end)) + "</font>" + escapeHtml(line.slice(end));
    }

    function escapeHtml(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    // Parent folder relative to home, "Documents / Lease".
    function place(hit) {
        const parent = Files.tilde(hit.parent);
        if (parent === "~")
            return "Home";
        // Outside home the absolute path reads better as is.
        if (!parent.startsWith("~/"))
            return parent;
        return parent.slice(2).split("/").join(" / ");
    }

    function handleKey(event) {
        const ctrl = event.modifiers & Qt.ControlModifier;
        switch (event.key) {
        case Qt.Key_Escape:
            desk.closeSearch();
            break;
        case Qt.Key_Up:
            move(-1);
            break;
        case Qt.Key_Down:
            move(1);
            break;
        case Qt.Key_PageUp:
            move(-8);
            break;
        case Qt.Key_PageDown:
            move(8);
            break;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            accept(ctrl);
            break;
        case Qt.Key_Tab:
            if (pathMode)
                completePath();
            break;
        case Qt.Key_Space:
            if (!inList || !current)
                return false;
            desk.quickLookEntries(ordered.filter(h => !h.dir), ordered.filter(h => !h.dir).indexOf(current));
            break;
        case Qt.Key_C:
            if (!ctrl || !inList || !current)
                return false;
            Files.request("copyText", {
                "text": current.path
            });
            desk.toast("Copied the path");
            break;
        default:
            return false;
        }
        return true;
    }

    onContentChanged: run()
    onRootChanged: if (!pathMode && query.trim() !== "") run()

    Connections {
        target: Files

        function onSearchResults(search, hits, done) {
            if (search !== panel.search)
                return;
            panel.hits = panel.hits.concat(hits);
            panel.done = done;
        }
    }

    Timer {
        id: debounce

        interval: 120
        onTriggered: panel.run()
    }

    // The query row: a big field, then the scope and content chips.
    Item {
        id: top

        width: parent.width
        height: 48

        Glyph {
            id: lens

            x: 14
            anchors.verticalCenter: parent.verticalCenter
            text: FileIcons.search
            size: 20
            color: Theme.inkDim
        }

        TextInput {
            id: field

            anchors.left: lens.right
            anchors.leftMargin: 12
            anchors.right: chips.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            clip: true
            font.family: Theme.font
            font.pixelSize: 19
            color: Theme.ink
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            renderType: Text.NativeRendering
            onTextEdited: {
                panel.inList = false;
                debounce.restart();
            }
            Keys.onPressed: event => {
                if (panel.handleKey(event))
                    event.accepted = true;
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: field.text === ""
                text: "Find files and folders in " + panel.scopeName
                font: field.font
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }
        }

        Row {
            id: chips

            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            visible: !panel.pathMode

            Repeater {
                model: [
                    {
                        "id": "scope",
                        "text": panel.scope === "home" || panel.root === Files.home ? "Home" : "In " + panel.scopeName,
                        "glyph": panel.scope === "home" || panel.root === Files.home ? FileIcons.places.home : FileIcons.kinds.folder,
                        "on": false
                    },
                    {
                        "id": "content",
                        "text": "Inside files",
                        "glyph": FileIcons.kinds.text,
                        "on": panel.content
                    }
                ]

                Rectangle {
                    id: chip

                    required property var modelData

                    width: chipRow.implicitWidth + 22
                    height: 30
                    radius: 15
                    color: chip.modelData.on ? Theme.accent : (chipMouse.containsMouse ? Theme.fillHover : Theme.fill)

                    Row {
                        id: chipRow

                        anchors.centerIn: parent
                        spacing: 6

                        Glyph {
                            anchors.verticalCenter: parent.verticalCenter
                            text: chip.modelData.glyph
                            size: 14
                            color: chip.modelData.on ? Theme.onAccent : Theme.ink
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: chip.modelData.text
                            font.family: Theme.font
                            font.pixelSize: 12
                            color: chip.modelData.on ? Theme.onAccent : Theme.ink
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        id: chipMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            // Toggling rebuilds the chips, this delegate
                            // included, so nothing may run after it.
                            field.forceActiveFocus();
                            if (chip.modelData.id === "content")
                                panel.content = !panel.content;
                            else
                                panel.scope = panel.scope === "home" ? "folder" : "home";
                        }
                    }
                }
            }
        }
    }

    ListView {
        id: list

        anchors.top: top.bottom
        anchors.topMargin: 6
        anchors.bottom: hints.top
        anchors.bottomMargin: 6
        width: panel.wide ? parent.width - card.width - 16 : parent.width
        clip: true
        model: panel.rows
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: row

            required property var modelData
            readonly property bool isHeader: modelData.header !== undefined
            readonly property var hit: modelData.hit || null
            readonly property bool lit: !isHeader && modelData.n === panel.selected
            readonly property bool best: !isHeader && modelData.n === 0 && panel.query.trim() !== "" && !panel.pathMode && hit.lineNo === undefined

            width: list.width
            height: isHeader ? 30 : (best ? 58 : 44)

            Text {
                visible: row.isHeader
                x: 14
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 6
                text: row.modelData.header || ""
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }

            Rectangle {
                visible: !row.isHeader
                anchors.fill: parent
                anchors.topMargin: 1
                anchors.bottomMargin: 1
                radius: 14
                color: row.lit ? Qt.alpha(Theme.accent, 0.2) : (hitMouse.containsMouse ? Qt.alpha(Theme.ink, 0.05) : "transparent")

                FileThumb {
                    id: thumb

                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: row.best ? 40 : 30
                    height: width
                    radius: 6
                    entry: row.hit
                }

                Column {
                    anchors.left: thumb.right
                    anchors.leftMargin: 12
                    anchors.right: date.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Row {
                        width: parent.width
                        spacing: 10

                        Text {
                            id: name

                            width: Math.min(implicitWidth, parent.width * (row.hit && row.hit.lineNo !== undefined ? 0.45 : 0.62))
                            text: row.hit ? (panel.pathMode || panel.query.trim() === "" ? panel.escapeHtml(row.hit.name) : panel.marked(row.hit.name, row.hit.ranges)) : ""
                            textFormat: Text.StyledText
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.ink
                            renderType: Text.NativeRendering
                        }
                        Text {
                            width: parent.width - name.width - 10
                            anchors.baseline: name.baseline
                            visible: !row.best
                            text: row.hit ? (row.hit.lineNo !== undefined ? panel.markedLine(row.hit.line || "") : panel.escapeHtml(panel.place(row.hit) + (row.hit.dir && row.hit.items >= 0 ? ", " + row.hit.items + (row.hit.items === 1 ? " item" : " items") : ""))) : ""
                            textFormat: Text.StyledText
                            elide: Text.ElideRight
                            font.family: Theme.font
                            font.pixelSize: 12
                            color: Theme.inkDim
                            renderType: Text.NativeRendering
                        }
                    }
                    Text {
                        visible: row.best
                        width: parent.width
                        text: row.hit ? panel.place(row.hit) + ", edited " + Files.formatDate(row.hit.mtime) : ""
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: 12
                        color: Theme.inkDim
                        renderType: Text.NativeRendering
                    }
                }

                Text {
                    id: date

                    anchors.right: parent.right
                    anchors.rightMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.lit ? "Open \u21b5" : (row.hit ? Files.formatDate(row.hit.used || row.hit.mtime) : "")
                    font.family: Theme.font
                    font.pixelSize: 12
                    color: Theme.inkFaint
                    renderType: Text.NativeRendering
                }

                MouseArea {
                    id: hitMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        panel.selected = row.modelData.n;
                        panel.inList = true;
                        field.forceActiveFocus();
                    }
                    onDoubleClicked: panel.activate(row.hit, false)
                }
            }
        }

        Text {
            anchors.centerIn: parent
            visible: panel.rows.length === 0
            text: panel.pathMode ? "No folder matches this path" : (panel.query.trim() === "" ? "Nothing opened recently" : (panel.done ? "No files match \u201c" + panel.query + "\u201d" : "Searching\u2026"))
            font.family: Theme.font
            font.pixelSize: 14
            color: Theme.inkFaint
            renderType: Text.NativeRendering
        }
    }

    // Preview of the selected hit (v2-2) when there is room for it.
    Rectangle {
        id: card

        anchors.top: top.bottom
        anchors.topMargin: 8
        anchors.bottom: hints.top
        anchors.bottomMargin: 8
        anchors.right: parent.right
        width: 300
        visible: panel.wide && panel.current !== null
        radius: 20
        color: Qt.alpha(Theme.ink, 0.06)

        FileThumb {
            id: big

            x: 16
            y: 16
            width: parent.width - 32
            height: Math.min(200, parent.height * 0.45)
            radius: 12
            size: "x-large"
            entry: panel.current
        }

        Column {
            anchors.top: big.bottom
            anchors.topMargin: 14
            x: 16
            width: parent.width - 32
            spacing: 4

            Text {
                width: parent.width
                text: panel.current ? panel.current.name : ""
                wrapMode: Text.WrapAnywhere
                maximumLineCount: 2
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: 15
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
            Text {
                width: parent.width
                text: panel.current ? (panel.current.dir ? "Folder" : panel.current.kind.charAt(0).toUpperCase() + panel.current.kind.slice(1) + ", " + Files.formatSize(panel.current.size)) + ", in " + panel.place(panel.current) : ""
                wrapMode: Text.Wrap
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }

            Item {
                width: 1
                height: 8
            }

            Repeater {
                model: [
                    {
                        "glyph": FileIcons.open,
                        "text": panel.current && panel.current.dir ? "Open folder" : "Open",
                        "keys": ["Enter"],
                        "run": () => panel.activate(panel.current, false)
                    },
                    {
                        "glyph": FileIcons.folderOpen,
                        "text": "Show in folder",
                        "keys": ["Ctrl", "Enter"],
                        "run": () => panel.activate(panel.current, true)
                    },
                    {
                        "glyph": FileIcons.link,
                        "text": "Copy path",
                        "keys": ["Ctrl", "C"],
                        "run": () => {
                            Files.request("copyText", {
                                "text": panel.current.path
                            });
                            panel.desk.toast("Copied the path");
                        }
                    },
                    {
                        "glyph": FileIcons.eye,
                        "text": "Quick Look",
                        "keys": ["Space"],
                        "run": () => panel.desk.quickLookEntries([panel.current], 0)
                    }
                ]

                Item {
                    id: action

                    required property var modelData

                    width: parent.width
                    height: 32
                    visible: !(modelData.text === "Quick Look" && panel.current && panel.current.dir)

                    Rectangle {
                        anchors.fill: parent
                        anchors.leftMargin: -6
                        anchors.rightMargin: -6
                        radius: 8
                        color: actionMouse.containsMouse ? Theme.fill : "transparent"
                    }
                    Glyph {
                        id: actionGlyph

                        anchors.verticalCenter: parent.verticalCenter
                        text: action.modelData.glyph
                        size: 15
                        color: Theme.inkDim
                    }
                    Text {
                        anchors.left: actionGlyph.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: action.modelData.text
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: Theme.ink
                        renderType: Text.NativeRendering
                    }
                    KeyHint {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        keys: action.modelData.keys
                    }
                    MouseArea {
                        id: actionMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: action.modelData.run()
                    }
                }
            }
        }
    }

    Row {
        id: hints

        anchors.bottom: parent.bottom
        x: 12
        height: 26
        spacing: 16

        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            keys: ["Up", "Down"]
            text: "Move"
        }
        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            keys: ["Space"]
            text: "Quick Look"
        }
        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            keys: ["Ctrl", "Enter"]
            text: "Show in folder"
        }
        KeyHint {
            anchors.verticalCenter: parent.verticalCenter
            keys: ["/"]
            text: "Type a path like ~/Doc"
        }
    }
}
