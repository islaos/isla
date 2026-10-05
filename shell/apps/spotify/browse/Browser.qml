// Spotify search and library browser, with drill-in pages for albums, artists and playlists.
import QtQuick
import qs.apps.spotify
import qs.services.state
import qs.ui

// Search and library. A search field on top, the lists as tabs under it,
// and one list that can drill into albums, artists and your own playlists
// (each drill is a page on a stack; Left or Esc pops it). Keys arrive
// through `keyHandler` (set by SpotifyView) so the field and the list share
// one keyboard model.
Item {
    id: browser

    property bool shown: false
    // function(event, inField) -> bool, owned by the view.
    property var keyHandler: null

    readonly property int searchHeight: 52
    readonly property int tabsHeight: 30
    readonly property int rowHeight: 46
    readonly property int visibleRows: 6

    readonly property var sections: [
        { id: "search", label: "Search" },
        { id: "playlists", label: "Playlists" },
        { id: "liked", label: "Liked Songs" },
        { id: "queue", label: "Queue" },
        { id: "devices", label: "Devices" }
    ]
    property string section: "search"
    property var stack: []
    // Pages are plain JS objects mutated in place; bumping this re-runs the
    // bindings that read them (the page object itself never changes).
    property int revision: 0
    readonly property var page: stack.length > 0 ? stack[stack.length - 1] : null
    readonly property var rows: {
        revision;
        return page ? page.rows : [];
    }
    readonly property bool pageLoading: {
        revision;
        return page !== null && page.loading;
    }
    readonly property string pageError: {
        revision;
        return page ? page.error : "";
    }
    readonly property int depth: stack.length
    readonly property var selectedRow: selected >= 0 && selected < rows.length ? rows[selected] : null
    property int selected: -1
    readonly property string query: input.text.trim()
    readonly property bool inField: input.activeFocus
    property var cache: ({})

    readonly property string playingUri: Spotify.track ? Spotify.track.uri : ""

    // Emitted after Enter or a click started something.
    signal played

    implicitHeight: searchHeight + tabsHeight + 6 + visibleRows * rowHeight

    function rootSpec(sec) {
        if (sec === "search")
            return query === "" ? { key: "recent", kind: "recent" } : { key: "search:" + query, kind: "search", arg: query };
        return { key: sec, kind: sec };
    }

    function makePage(spec, title) {
        return { key: spec.key, kind: spec.kind, arg: spec.arg, title: title || "", rows: [], next: "", loading: true, error: "", loadingMore: false, lastSelected: -1 };
    }

    function touch() {
        revision++;
    }

    function load(p, force) {
        const cacheable = ["playlists", "liked", "playlist", "album", "artist", "search"].indexOf(p.kind) >= 0;
        const hit = cache[p.key];
        const first = p.rows.length === 0;
        if (!force && cacheable && hit && Date.now() - hit.at < 60000) {
            p.rows = hit.rows;
            p.next = hit.next;
            p.loading = false;
            touch();
            if (p === page)
                selectFirst();
            return;
        }
        p.loading = true;
        p.error = "";
        touch();
        Spotify.load(p.kind, p.arg, res => {
            p.rows = res.rows;
            p.next = res.next;
            p.error = res.error;
            p.loading = false;
            if (!res.error && cacheable)
                browser.cache[p.key] = { rows: res.rows, next: res.next, at: Date.now() };
            if (browser.stack.indexOf(p) < 0)
                return;
            browser.touch();
            if (p === browser.page) {
                if (first || browser.selected >= p.rows.length)
                    browser.selectFirst();
            }
        });
    }

    function loadMore() {
        const p = page;
        if (!p || !p.next || p.loadingMore)
            return;
        p.loadingMore = true;
        Spotify.loadMore(p.kind, p.arg, p.next, res => {
            p.loadingMore = false;
            if (res.error)
                return;
            p.rows = p.rows.concat(res.rows);
            p.next = res.next;
            delete browser.cache[p.key];
            browser.touch();
        });
    }

    function reset(sec) {
        section = sec;
        const p = makePage(rootSpec(sec));
        stack = [p];
        selected = -1;
        load(p, p.kind === "queue" || p.kind === "devices");
        swap(0);
    }

    // Queue and devices go stale the moment you leave them; reload on entry.
    function setSection(sec) {
        if (sec !== section || depth !== 1 || sec === "queue" || sec === "devices")
            reset(sec);
    }

    function refreshLive() {
        if (depth === 1 && (section === "queue" || section === "devices"))
            load(page, true);
    }

    function cycleSection(delta) {
        let at = 0;
        for (let i = 0; i < sections.length; i++)
            if (sections[i].id === section)
                at = i;
        reset(sections[(at + delta + sections.length) % sections.length].id);
    }

    function selectable(i) {
        return i >= 0 && i < rows.length && rows[i].kind !== "header";
    }

    function selectFirst() {
        for (let i = 0; i < rows.length; i++) {
            if (selectable(i)) {
                select(i);
                return;
            }
        }
        selected = -1;
    }

    function select(i) {
        selected = i;
        list.positionViewAtIndex(i, ListView.Contain);
        // Headers sit above their first row; keep them in view at the top.
        if (i > 0 && rows[i - 1].kind === "header")
            list.positionViewAtIndex(i - 1, ListView.Contain);
        if (i >= rows.length - 4)
            loadMore();
    }

    function move(delta) {
        if (rows.length === 0)
            return;
        let i = Math.max(0, Math.min(rows.length - 1, (selected < 0 ? -1 : selected) + delta));
        const step = delta > 0 ? 1 : -1;
        while (i >= 0 && i < rows.length && !selectable(i))
            i += step;
        if (!selectable(i)) {
            // Ran off the end into a header: search back the other way.
            i = Math.max(0, Math.min(rows.length - 1, i));
            while (i >= 0 && i < rows.length && !selectable(i))
                i -= step;
        }
        if (selectable(i))
            select(i);
    }

    // Enter: play the selected row, or retry a page that failed to load.
    function activate(index) {
        if (page && page.error !== "") {
            load(page, true);
            return false;
        }
        const row = rows[index === undefined ? selected : index];
        if (!row)
            return false;
        if (Spotify.activate(row)) {
            played();
            return true;
        }
        return open(index === undefined ? selected : index);
    }

    function queueSelected() {
        const row = selectedRow;
        if (row && row.queueable)
            Spotify.addToQueue(row);
    }

    function open(index) {
        const row = rows[index];
        if (!row || !row.open)
            return false;
        page.lastSelected = selected;
        const p = makePage({ key: row.open.kind + ":" + row.open.id, kind: row.open.kind, arg: row.open }, row.open.title);
        stack = stack.concat([p]);
        selected = -1;
        load(p, false);
        swap(1);
        return true;
    }

    function back() {
        if (depth <= 1)
            return false;
        stack = stack.slice(0, -1);
        swap(-1);
        if (page.lastSelected >= 0)
            select(page.lastSelected);
        else
            selectFirst();
        return true;
    }

    function focusField(text) {
        if (text !== undefined)
            input.text = text;
        input.forceActiveFocus();
        input.cursorPosition = input.text.length;
    }

    function clearField() {
        input.text = "";
    }

    // Slides the list in from the side a page came from.
    function swap(direction) {
        swapAnim.stop();
        slide.from = direction * 22;
        swapAnim.start();
    }

    onQueryChanged: searchDebounce.restart()

    Timer {
        id: searchDebounce

        interval: 220
        onTriggered: {
            if (browser.section === "search" && browser.depth >= 1) {
                const p = browser.makePage(browser.rootSpec("search"));
                browser.stack = [p];
                browser.selected = -1;
                browser.load(p, false);
            }
        }
    }

    // Keep the queue honest as songs change.
    Connections {
        target: Spotify

        function onTrackChanged() {
            if (browser.shown && browser.page && browser.page.kind === "queue")
                browser.load(browser.page, true);
        }
    }

    Reveal {
        shown: browser.shown
        delay: 40
        width: parent.width
        height: browser.searchHeight
        fromScale: 0.97

        Glyph {
            x: 22
            anchors.verticalCenter: parent.verticalCenter
            size: 19
            color: input.activeFocus ? Theme.ink : Theme.inkDim
            text: Theme.glyph.search
        }

        TextInput {
            id: input

            x: 52
            width: parent.width - x - 22
            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.font
            font.pixelSize: 17
            color: Theme.ink
            selectionColor: Qt.alpha(Theme.accent, 0.45)
            selectedTextColor: Theme.ink
            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
                visible: input.activeFocus
            }
            clip: true
            Accessible.name: "Search Spotify"

            Keys.onPressed: event => {
                if (browser.keyHandler && browser.keyHandler(event, true))
                    event.accepted = true;
            }
            onActiveFocusChanged: {
                if (activeFocus && browser.section !== "search")
                    browser.reset("search");
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: "Search songs, artists, albums and playlists"
                font: input.font
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                visible: !input.activeFocus
                onClicked: browser.focusField()
            }
        }
    }

    Reveal {
        shown: browser.shown
        delay: 80
        y: browser.searchHeight
        width: parent.width
        height: browser.tabsHeight
        fromScale: 0.98

        Spring {
            id: tabX

            target: tabs.currentItem ? tabs.x + tabs.currentItem.x : 0
            response: 0.32
            dampingFraction: 0.84
        }
        Spring {
            id: tabW

            target: tabs.currentItem ? tabs.currentItem.width : 0
            response: 0.32
            dampingFraction: 0.84
        }

        Item {
            anchors.fill: parent
            opacity: browser.depth <= 1 ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                x: tabX.value
                width: tabW.value
                height: 28
                anchors.verticalCenter: parent.verticalCenter
                radius: 14
                color: Theme.fill
            }

            Row {
                id: tabs

                property Item currentItem: null

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    model: browser.sections

                    delegate: Item {
                        id: tab

                        required property var modelData
                        readonly property bool current: browser.section === modelData.id

                        width: label.implicitWidth + 24
                        height: 28
                        onCurrentChanged: if (current) tabs.currentItem = tab
                        Component.onCompleted: if (current) tabs.currentItem = tab
                        Accessible.role: Accessible.PageTab
                        Accessible.name: modelData.label

                        Text {
                            id: label

                            anchors.centerIn: parent
                            text: tab.modelData.label
                            font.family: Theme.font
                            font.pixelSize: 13
                            color: tab.current ? Theme.ink : (tabMouse.containsMouse ? Theme.ink : Theme.inkDim)
                            renderType: Text.NativeRendering
                        }
                        MouseArea {
                            id: tabMouse

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: browser.setSection(tab.modelData.id)
                        }
                    }
                }
            }

            Text {
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                visible: browser.selectedRow !== null && browser.selectedRow.queueable === true
                text: "Shift Enter to queue"
                font.family: Theme.font
                font.pixelSize: 11
                color: Theme.inkFaint
                renderType: Text.NativeRendering
            }
        }

        // Inside an album, artist or playlist: where you are, and the way back.
        Row {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            opacity: browser.depth > 1 ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }

            CircleButton {
                anchors.verticalCenter: parent.verticalCenter
                diameter: 28
                quiet: true
                label: "Back"
                glyph: Icons.back
                onClicked: browser.back()
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: browser.page ? browser.page.title : ""
                width: Math.min(implicitWidth, 360)
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Text.NativeRendering
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: !browser.page ? "" : browser.page.kind === "album" ? "Album" : browser.page.kind === "artist" ? "Artist" : browser.page.kind === "playlist" ? "Playlist" : ""
                font.family: Theme.font
                font.pixelSize: 12
                color: Theme.inkDim
                renderType: Text.NativeRendering
            }
        }
    }

    Reveal {
        shown: browser.shown
        delay: 110
        x: 8
        y: browser.searchHeight + browser.tabsHeight + 6
        width: parent.width - 16
        height: browser.visibleRows * browser.rowHeight
        fromScale: 0.98
        transformOrigin: Item.Top

        Item {
            id: pane

            width: parent.width
            height: parent.height
            clip: true

            SequentialAnimation {
                id: swapAnim

                ParallelAnimation {
                    NumberAnimation {
                        id: slide

                        target: pane
                        property: "x"
                        to: 0
                        duration: 260
                        easing.type: Easing.OutCubic
                    }
                    NumberAnimation {
                        target: pane
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Spring {
                id: highlightY

                target: list.currentItem ? list.currentItem.y : 0
                response: 0.3
                dampingFraction: 0.82
            }

            ListView {
                id: list

                anchors.fill: parent
                model: browser.rows
                currentIndex: browser.selected
                highlightFollowsCurrentItem: false
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                visible: browser.rows.length > 0
                onAtYEndChanged: if (atYEnd) browser.loadMore()

                Rectangle {
                    y: highlightY.value
                    z: -1
                    width: list.width
                    height: browser.rowHeight
                    radius: 16
                    color: Qt.alpha(Theme.accent, 0.2)
                    visible: browser.selected >= 0
                }

                delegate: ResultRow {
                    width: list.width
                    current: index === browser.selected
                    playing: modelData.uri !== undefined && modelData.uri !== "" && (modelData.uri === browser.playingUri || modelData.uri === Spotify.contextUri)
                    onHovered: i => browser.selected = i
                    onPicked: i => browser.activate(i)
                    onOpened: i => browser.open(i)
                }
            }

            // Loading: quiet placeholder rows in the shape of the real ones.
            Column {
                id: skeleton

                width: parent.width
                visible: browser.pageLoading && browser.rows.length === 0
                opacity: 0.6

                SequentialAnimation on opacity {
                    running: skeleton.visible
                    loops: Animation.Infinite

                    NumberAnimation {
                        to: 1
                        duration: 700
                        easing.type: Easing.InOutSine
                    }
                    NumberAnimation {
                        to: 0.5
                        duration: 700
                        easing.type: Easing.InOutSine
                    }
                }

                Repeater {
                    model: 5

                    delegate: Item {
                        required property int index

                        width: skeleton.width
                        height: browser.rowHeight

                        Rectangle {
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 34
                            height: 34
                            radius: 7
                            color: Theme.fill
                        }
                        Rectangle {
                            x: 54
                            y: 13
                            width: 120 + (index * 47) % 110
                            height: 9
                            radius: 4.5
                            color: Theme.fill
                        }
                        Rectangle {
                            x: 54
                            y: 27
                            width: 70 + (index * 31) % 60
                            height: 7
                            radius: 3.5
                            color: Theme.fill
                        }
                    }
                }
            }

            // Empty and error states: say what happened and what to do.
            Column {
                x: 14
                y: 10
                width: parent.width - 28
                spacing: 4
                visible: browser.page !== null && !browser.pageLoading && (browser.pageError !== "" || browser.rows.length === 0)

                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    text: {
                        const p = browser.pageError !== "" || browser.revision >= 0 ? browser.page : null;
                        if (!p)
                            return "";
                        if (p.error !== "")
                            return "Couldn\u2019t load this list";
                        return {
                            recent: "Start typing to search Spotify",
                            search: "No results for \u201c" + browser.query + "\u201d",
                            playlists: "No playlists yet",
                            liked: "No liked songs yet",
                            queue: "The queue is empty",
                            devices: "No devices online",
                            playlist: "This playlist is empty",
                            album: "This album has no playable songs",
                            artist: "No albums from this artist"
                        }[p.kind] || "";
                    }
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Text.NativeRendering
                }
                Text {
                    width: parent.width
                    wrapMode: Text.WordWrap
                    lineHeight: 1.15
                    text: {
                        const p = browser.pageError !== "" || browser.revision >= 0 ? browser.page : null;
                        if (!p)
                            return "";
                        if (p.error !== "")
                            return p.error + " Press Enter to try again.";
                        return {
                            recent: "Songs you played recently show up here.",
                            search: "Check the spelling, or try an artist or album name.",
                            playlists: "Playlists you make or follow in Spotify show up here.",
                            liked: "Save songs with the heart in the player and they show up here.",
                            queue: "Play something, or press Shift Enter on a song to queue it.",
                            devices: "Start spotifyd, or open Spotify on a phone or speaker.",
                            playlist: "Add songs to it in Spotify.",
                            album: "Spotify may not offer it in your country.",
                            artist: "Try playing the artist from search instead."
                        }[p.kind] || "";
                    }
                    font.family: Theme.font
                    font.pixelSize: 13
                    color: Theme.inkDim
                    renderType: Text.NativeRendering
                }
            }
        }
    }
}
