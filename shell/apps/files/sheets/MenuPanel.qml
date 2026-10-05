pragma ComponentBehavior: Bound

// One column of a ContextMenu, built from plain item objects.
import QtQuick
import qs.apps.files
import qs.services.state
import qs.ui

// One column of a ContextMenu. Items are plain objects:
//   { text, glyph, shortcut, danger, enabled, checked, action, sub }
//   { separator: true }   { header: "PDF documents" }
// `sub` (a function returning items) marks a submenu row.
Rectangle {
    id: panel

    property var items: []
    property int current: -1
    // The row whose submenu is open stays lit while the pointer is in it.
    property int held: -1

    signal triggered(int index)
    signal entered(int index)

    readonly property real rowHeight: 32

    function selectable(i) {
        const item = items[i];
        return item !== undefined && !item.separator && !item.header && item.enabled !== false;
    }

    function heightOf(item) {
        return item.separator ? 9 : (item.header ? 24 : rowHeight);
    }

    function rowY(i) {
        let y = 6;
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

    width: 236
    height: column.implicitHeight + 12
    radius: 14
    color: Qt.tint(Theme.pill, Qt.alpha(Theme.ink, 0.11))
    border.width: 1
    border.color: Qt.alpha(Theme.ink, 0.08)

    Column {
        id: column

        x: 6
        y: 6
        width: panel.width - 12

        Repeater {
            model: panel.items

            Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool lit: (panel.current === index || panel.held === index) && panel.selectable(index)
                readonly property color inkColor: lit ? Theme.onAccent : (modelData.danger ? Theme.danger : Theme.ink)

                width: column.width
                height: panel.heightOf(modelData)

                Rectangle {
                    visible: row.modelData.separator === true
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    height: 1
                    color: Qt.alpha(Theme.ink, 0.1)
                }

                Text {
                    visible: row.modelData.header !== undefined
                    x: 10
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    text: row.modelData.header || ""
                    font.family: Theme.font
                    font.pixelSize: 11
                    color: Theme.inkFaint
                    renderType: Text.NativeRendering
                }

                Rectangle {
                    visible: !row.modelData.separator && row.modelData.header === undefined
                    anchors.fill: parent
                    radius: 9
                    color: row.lit ? Theme.accent : "transparent"
                    opacity: row.modelData.enabled === false ? 0.4 : 1

                    Glyph {
                        id: glyph

                        x: 8
                        width: 20
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.checked === true ? FileIcons.check : (row.modelData.glyph || "")
                        size: 16
                        color: row.inkColor
                    }
                    Text {
                        anchors.left: glyph.right
                        anchors.leftMargin: 8
                        anchors.right: trailing.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.text || ""
                        elide: Text.ElideRight
                        font.family: Theme.font
                        font.pixelSize: 13
                        color: row.inkColor
                        renderType: Text.NativeRendering
                    }
                    Text {
                        id: trailing

                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: row.modelData.sub ? FileIcons.chevron : (row.modelData.shortcut || "")
                        font.family: row.modelData.sub ? Theme.iconFont : Theme.font
                        font.pixelSize: row.modelData.sub ? 14 : 11
                        color: row.lit ? Theme.onAccent : Theme.inkFaint
                        renderType: Text.NativeRendering
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: panel.selectable(row.index)
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        panel.current = row.index;
                        panel.entered(row.index);
                    }
                    onClicked: panel.triggered(row.index)
                }
            }
        }
    }
}
