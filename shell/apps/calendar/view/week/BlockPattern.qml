// The two block patterns of the week: focus time stripes and the dashed outline of free time.
import QtQuick
import qs.services.state

Item {
    id: pattern

    required property var event
    property real radius: 10
    // False while the block is selected or an invite (they draw their own frame).
    property bool plain: true

    anchors.fill: parent

    Canvas {
        anchors.fill: parent
        visible: pattern.event.focus && pattern.plain
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.strokeStyle = "" + Theme.mix(Theme.sheet, Qt.color(pattern.event.color), 0.24);
            ctx.lineWidth = 6;
            for (let x = -height; x < width + height; x += 12) {
                ctx.beginPath();
                ctx.moveTo(x, height);
                ctx.lineTo(x + height, 0);
                ctx.stroke();
            }
        }
    }
    Canvas {
        anchors.fill: parent
        visible: pattern.event.free && pattern.plain
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            const r = pattern.radius;
            ctx.reset();
            ctx.strokeStyle = "" + pattern.event.color;
            ctx.lineWidth = 1;
            ctx.setLineDash([4, 3]);
            ctx.beginPath();
            ctx.moveTo(r, 0.5);
            ctx.arcTo(width - 0.5, 0.5, width - 0.5, height - 0.5, r);
            ctx.arcTo(width - 0.5, height - 0.5, 0.5, height - 0.5, r);
            ctx.arcTo(0.5, height - 0.5, 0.5, 0.5, r);
            ctx.arcTo(0.5, 0.5, width - 0.5, 0.5, r);
            ctx.stroke();
        }
    }
}
