pragma ComponentBehavior: Bound

// The launcher's clipboard mode (> first): pinned items, then the history, filtered by the query; Enter pastes, Delete removes, Clear history empties it.
import QtQuick
import qs.control.parts
import qs.launcher.parts
import qs.services.clipboard
import qs.services.state
import qs.ui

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

    function activate() {
        const item = items[selected];
        if (item)
            Clipboard.paste(item);
    }

    function remove() {
        const item = items[selected];
        if (!item)
            return;
        Clipboard.remove(item);
        // `items` has already lost the row: its last index is length - 1.
        selected = Math.min(selected, Math.max(0, items.length - 1));
    }

    Component.onCompleted: Clipboard.refresh()
    onQueryChanged: {
        selected = 0;
        list.positionViewAtBeginning();
        highlight.snap();
    }

    Spring {
        id: highlight

        target: body.selected * body.pitch
        response: 0.3
        dampingFraction: 0.82
    }

    ListView {
        id: list

        width: parent.width
        height: body.listHeight
        model: body.items
        spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Rectangle {
            y: highlight.value
            z: -1
            width: list.width
            height: 56
            radius: 16
            color: Theme.fill
            visible: body.items.length > 0
        }

        delegate: ClipRow {
            required property int index

            width: list.width
            height: 56
            current: index === body.selected
            onHovered: body.selected = index
            onClicked: {
                body.selected = index;
                body.activate();
            }
        }
    }

    Note {
        id: note

        width: parent.width
        visible: body.empty
        text: body.query === "" ? "Copy something and it shows here." : "Nothing copied matches \u201c" + body.query + "\u201d."
    }

    // The button and the keys on one row; what the history keeps on a dim
    // line under them, 8 below, so neither crowds the button.
    Item {
        id: footer

        y: (body.empty ? note.implicitHeight : body.listHeight) + 12
        width: parent.width
        height: 32 + 8 + policy.implicitHeight
        visible: Clipboard.loaded

        PillButton {
            small: true
            text: "Clear history"
            onClicked: Clipboard.clear()
        }

        KeyHint {
            x: parent.width - width - 4
            y: (32 - height) / 2
            keys: [["Enter", "paste"], ["Delete", "remove"]]
        }

        Text {
            id: policy

            x: 4
            y: 40
            width: parent.width - 8
            elide: Text.ElideRight
            text: Clipboard.cap + " items. Copies that apps mark as passwords are skipped."
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            color: Theme.inkDim
            renderType: Theme.textRendering
        }
    }
}
