pragma ComponentBehavior: Bound

// The switcher's strip: the workspace groups side by side, 16 apart, scrolled so the selected window stays in view.
import QtQuick
import qs.ui
import "../switcher.js" as Order

// More windows than the card's 1000 px hold scroll sideways: a step moves
// the strip only as far as the selected thumbnail needs (the list spring,
// 0.3 / 0.82), and a new run starts from the left edge at once.
Item {
    id: strip

    // Switcher.groups: {workspace, items: [{window, index}]}.
    property var groups: []
    property int selected: -1
    property bool capturing: false

    readonly property real full: Order.stripWidth(groups)
    property real want: 0

    signal picked(var toplevel)

    // A new run: back to the start, then to the selection, without motion.
    function reset() {
        want = 0;
        follow();
        scroll.snap();
    }

    function follow() {
        want = Order.follow(want, Order.offsetOf(groups, selected), width, full);
    }

    implicitHeight: row.implicitHeight
    clip: true
    onSelectedChanged: follow()
    onGroupsChanged: follow()

    Spring {
        id: scroll

        target: strip.want
        response: 0.3
        dampingFraction: 0.82
        epsilon: 0.5
        window: strip.Window.window
    }

    Row {
        id: row

        x: -Math.round(scroll.value)
        spacing: Order.groupGap

        Repeater {
            model: strip.groups

            delegate: WorkspaceGroup {
                required property var modelData

                workspace: modelData.workspace
                items: modelData.items
                selected: strip.selected
                capturing: strip.capturing
                // What the strip shows or is scrolling to, and a thumbnail
                // either side, so a step lands on a captured preview.
                viewLeft: strip.want - Order.thumbWidth - Order.thumbGap
                viewRight: strip.want + strip.width + Order.thumbWidth + Order.thumbGap
                onPicked: toplevel => strip.picked(toplevel)
            }
        }
    }
}
