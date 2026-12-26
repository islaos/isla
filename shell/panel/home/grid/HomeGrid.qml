pragma ComponentBehavior: Bound

// Home's widget grid: 4 columns, scrolling past the panel's height cap with faded edges.
import QtQuick
import qs.panel.home
import qs.panel.home.layout
import "../layout/layout.js" as Layout

Item {
    id: home

    property var deck: null
    property string screenName
    property var menu: null
    property var edit: null
    // Where the panel would start scrolling outside edit mode.
    property real foldY: 0
    readonly property alias drags: drags
    readonly property alias links: links
    // The panel is on screen: the widgets' content exists only then.
    property bool live: false
    // The id the hub's keyboard focus is on, "" for none.
    property string focused: ""

    readonly property int pitchX: 99
    readonly property int pitchY: 72
    readonly property int gap: 8
    readonly property var list: edit.list
    readonly property var ordered: Layout.order(list)
    readonly property var byId: list.reduce((all, i) => {
        all[i.id] = i;
        return all;
    }, {})
    readonly property int count: list.length
    readonly property real fullHeight: count > 0 ? Layout.rows(Widgets.specs, list) * pitchY - gap : 0
    // The loaded apps and notifications widgets, for the hub's keys.
    property var apps: null
    property var history: null

    function cell(id) {
        return stack.cell(id);
    }

    function span(item) {
        return Layout.dim(Widgets.specs, item);
    }

    GridLinks {
        id: links

        grid: home
    }

    function refreshParts() {
        apps = stack.cell("apps")?.content?.item ?? null;
        history = stack.cell("notifications")?.content?.item ?? null;
    }

    function reveal(id) {
        const item = byId[id];
        if (!item)
            return;
        const top = item.y * pitchY, bottom = top + stack.cell(id).height + 16;
        if (top < flick.contentY)
            flick.contentY = top;
        else if (bottom > flick.contentY + flick.height)
            flick.contentY = bottom - flick.height;
    }

    onFocusedChanged: if (focused !== "")
        reveal(focused)
    onLiveChanged: if (live) {
        flick.contentY = 0;
        Qt.callLater(refreshParts);
    }
    onListChanged: Qt.callLater(refreshParts)

    FadeScroll {
        id: flick

        anchors.fill: parent
        contentHeight: home.fullHeight + 16 + (home.edit.drag.moving ? home.pitchY : 0)
        interactive: !home.edit.drag.moving

        DragLayer {
            id: drags

            x: 16
            y: 8
            width: parent.width - 32
            height: home.fullHeight
            grid: home
            scroll: flick
        }

        CellStack {
            id: stack

            x: 16
            y: 8
            width: parent.width - 32
            height: home.fullHeight
            grid: home
        }
    }
}
