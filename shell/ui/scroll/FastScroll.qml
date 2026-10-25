// A fast-scroll bar over a list's right edge: a thumb to drag through long lists, an index bubble beside it, quiet at rest.
import QtQuick
import qs.services.state

// Place it over the list's right edge, as tall as the list: a 16 px hit
// strip that never changes size. Inside, a 6 px thumb (radius 3, at least
// 32 tall), `inkFaint` at rest and `inkDim` under the pointer or dragged;
// a 6 px `fill` track shows only then. The bar fades in while the list
// moves (`moving`, from the row window) or under the pointer, and out
// 700 ms after. Dragging the thumb, or pressing the track, emits seek()
// with the offset to show; while dragging, the bubble shows `key` (the
// row window's index key) 8 px to the left, centred on the thumb.
//
// The thumb is Isla.Scroll's ScrollThumb (ScrollKit): it follows `source`
// (the list's Spring) in C++, so scrolling runs no binding here.
Item {
    id: bar

    property QtObject source: null
    property real contentHeight: 0
    property real viewport: height
    property string key: ""
    property bool moving: false

    readonly property real range: Math.max(0, contentHeight - viewport)
    readonly property bool dragging: area.pressed
    readonly property bool hot: area.containsMouse || area.pressed
    readonly property real thumbHeight: contentHeight > 0 ? Math.max(32, Math.round(height * viewport / contentHeight)) : height

    // The list should show `offset` at once.
    signal seek(real offset)

    property Item _thumb: null
    property real _grab: 0

    // Seeks, then puts the bubble beside the thumb (set here, not bound:
    // the thumb moves every frame of any scroll).
    function seekTo(y) {
        const travel = height - thumbHeight;
        if (travel > 0)
            seek(Math.max(0, Math.min(1, (y - _grab) / travel)) * range);
        placeBubble();
    }

    function placeBubble() {
        const t = _thumb;
        if (t)
            bubble.y = Math.max(0, Math.min(height - bubble.height, t.y + t.height / 2 - bubble.height / 2));
    }

    width: 16
    visible: range > 1
    opacity: moving || hot ? 1 : 0

    Behavior on opacity {
        NumberAnimation {
            duration: bar.opacity < 0.5 ? 120 : 300
            easing.type: Easing.OutCubic
        }
    }

    Component.onCompleted: {
        _thumb = ScrollKit.thumb(bar, {
            x: 5,
            width: 6,
            source: Qt.binding(() => bar.source),
            range: Qt.binding(() => bar.range),
            height: Qt.binding(() => bar.thumbHeight)
        });
        face.parent = _thumb;
    }

    Rectangle {
        x: 5
        width: 6
        height: parent.height
        radius: 3
        color: Theme.fill
        opacity: bar.hot ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        id: face

        anchors.fill: parent
        radius: 3
        color: bar.hot ? Theme.inkDim : Theme.inkFaint

        Behavior on color {
            ColorAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        onPressed: mouse => {
            const t = bar._thumb;
            const onThumb = t && mouse.y >= t.y && mouse.y <= t.y + t.height;
            bar._grab = onThumb ? mouse.y - t.y : bar.thumbHeight / 2;
            if (!onThumb)
                bar.seekTo(mouse.y);
            else
                bar.placeBubble();
        }
        onPositionChanged: mouse => {
            if (pressed)
                bar.seekTo(mouse.y);
        }
    }

    IndexBubble {
        id: bubble

        anchors.right: parent.left
        anchors.rightMargin: 3
        text: bar.key
        shown: bar.dragging
    }
}
