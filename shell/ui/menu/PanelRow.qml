// One row of a MenuPanel: a separator, a section header, or an item with its glyph, text and shortcut or submenu chevron.
import QtQuick
import qs.services.state
import qs.ui
import qs.ui.motion

Item {
    id: root

    required property var modelData
    required property int index
    property real zoom: 1
    property bool lit: false
    property bool selectable: true
    signal moved
    signal clicked
    readonly property bool off: modelData.enabled === false
    // Lit is the selected tint (the launcher's and the lists'
    // selected row) in ink; a danger row keeps its color.
    readonly property color inkColor: off ? Theme.inkDisabled : (modelData.danger ? Theme.danger : Theme.ink)

    function px(size) {
        return Math.round(size * zoom);
    }

    Rectangle {
        visible: root.modelData.separator === true
        anchors.verticalCenter: parent.verticalCenter
        x: root.px(8)
        width: parent.width - 2 * x
        height: 1
        color: Theme.line
    }

    Text {
        visible: root.modelData.header !== undefined
        x: root.px(10)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.px(4)
        text: root.modelData.header || ""
        font.family: Theme.font
        font.pixelSize: Theme.fs(root.px(11))
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }

    Rectangle {
        visible: !root.modelData.separator && root.modelData.header === undefined
        anchors.fill: parent
        radius: root.px(9)
        color: root.lit ? Theme.selected : "transparent"

        Glyph {
            id: glyph

            x: root.px(8)
            width: root.px(20)
            anchors.verticalCenter: parent.verticalCenter
            text: root.modelData.checked === true ? Theme.glyph.check : (root.modelData.glyph || "")
            size: root.px(root.modelData.checked === true ? 16 : root.modelData.glyphSize || 16)
            color: root.inkColor
        }
        Text {
            anchors.left: glyph.right
            anchors.leftMargin: root.px(8)
            anchors.right: trailing.left
            anchors.rightMargin: root.px(8)
            anchors.verticalCenter: parent.verticalCenter
            text: root.modelData.text || ""
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fs(root.px(13))
            color: root.inkColor
            renderType: Theme.textRendering
        }
        Text {
            id: trailing

            anchors.right: parent.right
            anchors.rightMargin: root.px(10)
            anchors.verticalCenter: parent.verticalCenter
            text: root.modelData.sub ? Theme.glyph.chevronRight : (root.modelData.shortcut || "")
            font.family: root.modelData.sub ? Theme.iconFont : Theme.font
            font.pixelSize: Theme.fs(root.modelData.sub ? root.px(14) : root.px(11))
            color: root.off ? Theme.inkDisabled : root.lit ? Theme.inkDim : Theme.inkFaint
            renderType: Theme.textRendering
        }
    }

    MotionArea {
        anchors.fill: parent
        enabled: root.selectable
        cursorShape: Qt.PointingHandCursor
        onMoved: root.moved()
        onClicked: root.clicked()
    }
}
