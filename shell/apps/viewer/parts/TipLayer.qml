// Isla Viewer's tooltips: the hovered button's name and key in a tip chip 8 under it (over it near the foot), after a beat on a fresh hover, sliding between buttons.
import QtQuick
import qs.services.state

// Fills the frame, over everything in it. Buttons call track(button,
// hovered) and carry `tipTitle` and `tipKey`. A sweep along a row moves
// a shown tip at once; a fresh hover waits 300 ms, so passing over the
// head does not flash one. Tip 28 tall, radius 10, `tip` and `tipInk`,
// 12 text, the key a KeyCap; kept inside the frame.
Item {
    id: layer

    property var hovered: null
    property var target: null
    property bool shown: false

    function track(button, on) {
        if (on)
            hovered = button;
        else if (hovered === button)
            hovered = null;
    }

    function hide() {
        wait.stop();
        shown = false;
    }

    anchors.fill: parent

    onHoveredChanged: {
        if (hovered === null) {
            hide();
        } else if (shown) {
            target = hovered;
        } else {
            wait.restart();
        }
    }

    Timer {
        id: wait

        interval: 300
        onTriggered: {
            layer.target = layer.hovered;
            layer.shown = true;
        }
    }

    Rectangle {
        id: tip

        readonly property point at: layer.target ? layer.target.mapToItem(layer, 0, 0) : Qt.point(0, 0)
        readonly property bool below: at.y + (layer.target?.height ?? 0) + 8 + height <= layer.height - 8

        x: Math.round(Math.max(8, Math.min(layer.width - width - 8, at.x + ((layer.target?.width ?? 0) - width) / 2)))
        y: Math.round(below ? at.y + (layer.target?.height ?? 0) + 8 : at.y - height - 8)
        width: row.implicitWidth + (key.visible ? 16 : 24)
        height: 28
        radius: 10
        color: Theme.tip
        opacity: layer.shown ? 1 : 0
        visible: layer.shown || fade.running

        Behavior on opacity {
            NumberAnimation {
                id: fade

                duration: Theme.reducedMotion ? 0 : 120
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: row

            x: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: layer.target?.tipTitle ?? ""
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.tipInk
                renderType: Theme.textRendering
            }
            KeyCap {
                id: key

                anchors.verticalCenter: parent.verticalCenter
                visible: key.key !== ""
                key: layer.target?.tipKey ?? ""
            }
        }
    }
}
