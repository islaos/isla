pragma ComponentBehavior: Bound

// One column of a ContextMenu, built from plain item objects.
import QtQuick
import QtQuick.Effects
import qs.services.state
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

            Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool lit: (panel.current === index || panel.held === index) && panel.selectable(index)
                readonly property bool off: modelData.enabled === false
                // Lit is the selected tint (the launcher's and the lists'
                // selected row) in ink; a danger row keeps its color.
                readonly property color inkColor: off ? Theme.inkDisabled : (modelData.danger ? Theme.danger : Theme.ink)

                width: column.width
                height: panel.heightOf(modelData)

                Rectangle {
                    visible: row.modelData.separator === true
                    anchors.verticalCenter: parent.verticalCenter
                    x: panel.px(8)
                    width: parent.width - 2 * x
                    height: 1
                    color: Theme.line
                }

                Text {
                    visible: row.modelData.header !== undefined
                    x: panel.px(10)
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: panel.px(4)
                    text: row.modelData.header || ""
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(panel.px(11))
                    color: Theme.inkFaint
                    renderType: Theme.textRendering
                }

                Rectangle {
                    visible: !row.modelData.separator && row.modelData.header === undefined
                    anchors.fill: parent
                    radius: panel.px(9)
                    color: row.lit ? Theme.selected : "transparent"

                    Glyph {
                        id: glyph

                        x: panel.px(8)
                        width: panel.px(20)
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.checked === true ? Theme.glyph.check : (row.modelData.glyph || "")
                        size: panel.px(row.modelData.checked === true ? 16 : row.modelData.glyphSize || 16)
                        color: row.inkColor
                    }
                    Text {
                        anchors.left: glyph.right
                        anchors.leftMargin: panel.px(8)
                        anchors.right: trailing.left
                        anchors.rightMargin: panel.px(8)
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.text || ""
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: Theme.fs(panel.px(13))
                        color: row.inkColor
                        renderType: Theme.textRendering
                    }
                    Text {
                        id: trailing

                        anchors.right: parent.right
                        anchors.rightMargin: panel.px(10)
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.sub ? Theme.glyph.chevronRight : (row.modelData.shortcut || "")
                        font.family: row.modelData.sub ? Theme.iconFont : Theme.font
                        font.pixelSize: Theme.fs(row.modelData.sub ? panel.px(14) : panel.px(11))
                        color: row.off ? Theme.inkDisabled : row.lit ? Theme.inkDim : Theme.inkFaint
                        renderType: Theme.textRendering
                    }
                }

                MotionArea {
                    anchors.fill: parent
                    enabled: panel.selectable(row.index)
                    cursorShape: Qt.PointingHandCursor
                    onMoved: {
                        panel.current = row.index;
                        panel.entered(row.index);
                    }
                    onClicked: panel.triggered(row.index)
                }
            }
        }
    }
}
