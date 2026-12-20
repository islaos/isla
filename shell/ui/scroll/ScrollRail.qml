// The hover scroll bar's rail: a 16 px strip on a pane's right edge, hidden until the pointer is on it, with a 6 px thumb to drag.
import QtQuick
import qs.services.state

// Shared by FastScroll (Spotify's springing lists) and EdgeScroll (any
// Flickable). At rest only the thumb shows, a faint hint at 45%; the
// pointer on the strip, or a drag, fades in a 6 px `fill` track and brings
// the thumb to full (radius 3, at least 32 tall, `inkFaint`, `inkDim`
// while dragged), and they fade back once it leaves (storybook scrollbar.css).
// The thumb is Isla.Scroll's ScrollThumb (ScrollKit): it follows
// `source`'s `sourceProperty` over `range` in C++, so scrolling runs no
// binding here. Pressing the track or dragging the thumb emits
// seek(fraction): 0 shows the start, 1 the end. The wheel passes through
// to the pane under the strip.
Item {
    id: rail

    property QtObject source: null
    property string sourceProperty: "value"
    property real range: 0
    property real thumbHeight: height

    readonly property bool dragging: area.pressed
    readonly property bool hot: area.containsMouse || area.pressed
    readonly property Item thumb: _thumb

    signal seek(real fraction)

    property Item _thumb: null
    property real _grab: 0

    function seekTo(y) {
        const travel = height - thumbHeight;
        if (travel > 0)
            seek(Math.max(0, Math.min(1, (y - _grab) / travel)));
    }

    width: 16

    Component.onCompleted: {
        _thumb = ScrollKit.thumb(rail, {
            x: 5,
            width: 6,
            source: Qt.binding(() => rail.source),
            sourceProperty: Qt.binding(() => rail.sourceProperty),
            range: Qt.binding(() => rail.range),
            height: Qt.binding(() => rail.thumbHeight)
        });
        face.parent = _thumb;
    }

    Rectangle {
        x: 5
        width: 6
        height: parent.height
        radius: 3
        color: Theme.fill
        opacity: rail.hot ? 1 : 0

        Behavior on opacity {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: rail.hot ? 120 : 300
                easing.type: Easing.OutCubic
            }
        }
    }

    Rectangle {
        id: face

        anchors.fill: parent
        radius: 3
        color: rail.dragging ? Theme.inkDim : Theme.inkFaint
        // At rest a faint hint of the position (scrollbar.css: 45%).
        opacity: rail.hot ? 1 : 0.45

        Behavior on opacity {
            enabled: !Theme.reducedMotion

            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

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
            const t = rail._thumb;
            const onThumb = t && mouse.y >= t.y && mouse.y <= t.y + t.height;
            rail._grab = onThumb ? mouse.y - t.y : rail.thumbHeight / 2;
            if (!onThumb)
                rail.seekTo(mouse.y);
        }
        onPositionChanged: mouse => {
            if (pressed)
                rail.seekTo(mouse.y);
        }
    }
}
