// A hub row's tooltip: the hovered button's name and keybind, over the row and centred on the button.
import QtQuick
import qs.services.state

// `target` carries `tipTitle` and `tipHint`; the tooltip stays inside
// its parent (HoverTip, over the row) and slides between buttons while shown. The tip
// chip, inverse in both modes, so it floats clear of the dock.
Rectangle {
    id: tip

    property var target: null
    property bool shown: false

    x: target ? Math.round(Math.max(0, Math.min(parent.width - width, target.mapToItem(parent, 0, 0).x + (target.width - width) / 2))) : 0
    y: -height - 6
    width: tipRow.implicitWidth + 20
    height: 26
    radius: height / 2
    color: Theme.tip
    opacity: shown ? 1 : 0
    scale: shown || Theme.reducedMotion ? 1 : 0.94
    transformOrigin: Item.Bottom
    visible: opacity > 0

    Behavior on x {
        enabled: tip.visible

        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: 120
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
        }
    }

    Row {
        id: tipRow

        anchors.centerIn: parent
        spacing: 7

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tip.target ? tip.target.tipTitle : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(12)
            font.weight: Font.Bold
            color: Theme.tipInk
            renderType: Theme.textRendering
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: tip.target ? tip.target.tipHint : ""
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            // No dim twin on the tip: its ink a third of the way back.
            color: Theme.mix(Theme.tipInk, Theme.tip, 0.3)
            renderType: Theme.textRendering
        }
    }
}
