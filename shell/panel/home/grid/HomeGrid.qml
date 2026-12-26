pragma ComponentBehavior: Bound

// Home's widget grid: 4 columns, scrolling past the panel's height cap with faded edges.
import QtQuick
import qs.panel.home
import qs.panel.home.layout
import qs.services.state
import "../layout/layout.js" as Layout
import "../layout/ops.js" as Ops

Item {
    id: home

    property var deck: null
    property string screenName
    property var menu: null
    // The panel is on screen: the widgets' content exists only then.
    property bool live: false
    // The id the hub's keyboard focus is on, "" for none.
    property string focused: ""

    readonly property int pitchX: 99
    readonly property int pitchY: 72
    readonly property int gap: 8
    readonly property var list: HomeLayout.shown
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

    function refreshParts() {
        apps = stack.cell("apps")?.content?.item ?? null;
        history = stack.cell("notifications")?.content?.item ?? null;
    }

    function open(id) {
        if (!deck || !byId[id])
            return;
        if (id === "notifications")
            deck.hub.run(() => deck.openScreen("notifications"));
        else if (id === "apps")
            IslaState.openLauncher(screenName);
        else
            deck.hub.open({
                key: id,
                id: id,
                kind: "glance",
                data: null
            });
    }

    // The keyboard's arrows: the index of the widget that way, -1 at the edge.
    function neighbor(index, key) {
        const dx = key === Qt.Key_Right ? 1 : key === Qt.Key_Left ? -1 : 0;
        const dy = key === Qt.Key_Down ? 1 : key === Qt.Key_Up ? -1 : 0;
        const id = Ops.neighbor(Widgets.specs, list, ordered[index].id, dx, dy);
        return ordered.findIndex(i => i.id === id);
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
        contentHeight: home.fullHeight + 16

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
