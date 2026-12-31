pragma ComponentBehavior: Bound

// The launcher's clipboard mode (> first, or Super+V): pinned items, then the history, filtered by the query; Enter pastes, Shift+Enter copies, Delete removes, Clear history empties it.
import QtQuick
import qs.launcher.parts
import qs.services.clipboard
import qs.services.state
import qs.ui
import qs.ui.scroll

// HANDOFF slice 11: rows 56 high, 4 apart, radius 16, the selected one on
// `fill`; six show, the rest scroll. Footer, 12 below: "Clear history"
// (small quiet) and the keys. The history is read from cliphist each time
// this mode opens.
LauncherBody {
    id: body

    readonly property var items: query === "" ? Clipboard.items : Clipboard.items.filter(i => Clipboard.matches(i, query))
    readonly property int pitch: 60
    readonly property int rows: Math.min(items.length, 6)
    readonly property real listHeight: rows > 0 ? rows * pitch - 4 : 0
    readonly property bool empty: Clipboard.loaded && items.length === 0
    contentHeight: !Clipboard.loaded ? 0 : (empty ? note.implicitHeight : listHeight) + 12 + footer.height
    property int selected: 0

    function move(delta) {
        if (items.length === 0)
            return;
        selected = (selected + delta + items.length) % items.length;
        list.positionViewAtIndex(selected, ListView.Contain);
    }

    // Enter or a click pastes into the window under the launcher;
    // Shift+Enter only copies. Either closes the launcher.
    function activate(copyOnly) {
        const item = items[selected];
        if (!item)
            return;
        if (copyOnly) {
            IslaState.closeLauncher();
            Clipboard.copy(item);
        } else {
            Clipboard.paste(item);
        }
    }

    // A row's right-click menu: paste, copy again, Forget last in danger.
    function menuOf(index) {
        return menus.items(() => selected = index, () => activate(false), () => activate(true), remove);
    }

    function remove() {
        const item = items[selected];
        if (!item)
            return;
        Clipboard.remove(item);
        // `items` has already lost the row: its last index is length - 1.
        selected = Math.min(selected, Math.max(0, items.length - 1));
    }

    ClipFeed {
        id: feed

        items: body.items
    }

    ClipMenu {
        id: menus
    }

    // A refresh that lands after the user moved (a copy made just before
    // Super+V comes in at the top) keeps the same item selected, so Enter
    // pastes what is highlighted. A pick already made took its item when
    // Enter was pressed (activate), so nothing resolved later changes it.
    // A new query starts again from the top match (onQueryChanged).
    property string syncedQuery: ""
    function update() {
        const kept = query === syncedQuery && selected < feed.count ? feed.keyAt(selected) : "";
        syncedQuery = query;
        feed.sync();
        const at = kept === "" ? -1 : items.findIndex(i => i.key === kept);
        if (at >= 0 && at !== selected) {
            selected = at;
            list.positionViewAtIndex(at, ListView.Contain);
        }
    }

    onItemsChanged: update()
    // The history is read again at once, not after the open motion: a
    // copy made just before Super+V must be what Enter pastes.
    Component.onCompleted: {
        feed.sync();
        Clipboard.refresh();
    }
    onQueryChanged: {
        selected = 0;
        list.positionViewAtBeginning();
        highlight.snap();
    }

    ListView {
        id: list

        width: parent.width
        height: body.listHeight
        model: feed.model
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        RowHighlight {
            id: highlight

            width: list.width
            index: body.selected
            pitch: body.pitch
            rowHeight: 56
            visible: body.items.length > 0
        }

        delegate: ClipRow {
            id: clipItem

            required property int index
            required property string itemKey

            entry: feed.byKey[itemKey] ?? feed.blank
            width: list.width
            height: 56
            current: index === body.selected
            onHovered: body.selected = index
            onClicked: {
                body.selected = index;
                body.activate();
            }
            onMenuRequested: (x, y) => {
                body.selected = index;
                body.menuRequested(body.menuOf(index), clipItem, x, y);
            }
        }

        EdgeScroll {}
    }

    Note {
        id: note

        width: parent.width
        visible: body.empty
        text: body.query === "" ? qsTrId("launcher.clipBody.copySomethingAndItShows") : qsTrId("launcher.clipBody.nothingCopiedMatches").arg(body.query)
    }

    ClipFooter {
        id: footer

        y: (body.empty ? note.implicitHeight : body.listHeight) + 12
        width: parent.width
    }
}
