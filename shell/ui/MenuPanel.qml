pragma ComponentBehavior: Bound

// One column of a ContextMenu, built from plain item objects.
import QtQuick
import QtQuick.Effects
import qs.services.state
import qs.ui.menu
import qs.ui.motion

// One column of a ContextMenu. Items are plain objects:
//   { text, glyph, glyphSize, shortcut, danger, enabled, checked, action, sub }
//   { separator: true }   { header: "PDF documents" }
// `sub` (a function returning items) marks a submenu row.
Rectangle {
    id: panel

    property var items: []
    property int current: -1
    // The row whose submenu is open stays lit while the pointer is in it.
    property int held: -1
    // Drawn larger by this factor: a web app's page menu at the page zoom,
    // so it matches the page's own menus. Sizes stay whole pixels.
    property real zoom: 1

    signal triggered(int index)
    signal entered(int index)

    readonly property real rowHeight: px(32)

    function px(size) {
        return Math.round(size * zoom);
    }

    function selectable(i) {
        const item = items[i];
        return item !== undefined && !item.separator && !item.header && item.enabled !== false;
    }

    function heightOf(item) {
        return item.separator ? px(9) : (item.header ? px(24) : rowHeight);
    }

    function rowY(i) {
        let y = px(6);
        for (let k = 0; k < i && k < items.length; k++)
            y += heightOf(items[k]);
        return y;
    }

    // Next selectable row from `current` in `step` direction, wrapping.
    function step(delta) {
        const n = items.length;
        if (n === 0)
            return;
        let i = current;
        for (let k = 0; k < n; k++) {
            i = (i + delta + n) % n;
            if (selectable(i)) {
                current = i;
                return;
            }
        }
    }

    width: px(236)
    height: column.implicitHeight + px(12)
    radius: px(14)
    // A menu: the overlay surface, ringed by a hairline and shadowed so it
    // reads over a same-colored view.
    color: Theme.overlay
    border.width: 1
    border.color: Theme.line

    RectangularShadow {
        anchors.fill: parent
        z: -1
        radius: panel.radius
        blur: 32
        offset.y: 12
        color: Theme.shadow
    }
    MotionPane {}

    Column {
        id: column

        x: panel.px(6)
        y: panel.px(6)
        width: panel.width - 2 * x

        Repeater {
            model: panel.items

            PanelRow {
                id: row

                zoom: panel.zoom
                lit: (panel.current === index || panel.held === index) && panel.selectable(index)
                selectable: panel.selectable(index)
                width: column.width
                height: panel.heightOf(modelData)
                onMoved: {
                    panel.current = index;
                    panel.entered(index);
                }
                onClicked: panel.triggered(index)
            }
        }
    }
}
