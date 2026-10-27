pragma ComponentBehavior: Bound

// Isla Viewer's folder strip under the well or floating on its foot: the folder's pictures and videos as thumbnails in Isla Files' order, the current one centred and ringed, the ends fading, a click opening a file.
import QtQuick
import qs.apps.viewer
import qs.services.state

// The mock's `.strip`: a `raised` group 80 tall, radius 22, padding 8
// (thumbnails radius 14: 22 minus 8), 8 apart. The list keeps the
// current file in the middle (it glides there, at once under reduced
// motion) and takes no flick: Left, Right, Home, End, the round buttons
// and a click move along it. Its ends fade over 48 px into the group.
// `ground` is its color: `raised` under the well, `overlay` on it.
Rectangle {
    id: strip

    readonly property bool hovered: hover.hovered
    property color ground: Theme.raised

    radius: 22
    color: ground
    clip: true

    HoverHandler {
        id: hover
    }

    ListView {
        id: list

        x: 8
        y: 8
        width: parent.width - 16
        height: 64
        orientation: ListView.Horizontal
        spacing: 8
        interactive: false
        model: Viewer.entries
        currentIndex: Viewer.index
        highlightRangeMode: ListView.StrictlyEnforceRange
        preferredHighlightBegin: width / 2 - 48
        preferredHighlightEnd: width / 2 + 48
        highlightMoveDuration: Theme.reducedMotion ? 0 : 240
        highlightFollowsCurrentItem: true
        reuseItems: true
        // A new model (Trash, Undo, the folder arriving) resets the
        // current index to 0 and drops the binding: take it back.
        onModelChanged: currentIndex = Qt.binding(() => Viewer.index)

        delegate: StripThumb {
            current: index === Viewer.index
            onPicked: i => Viewer.go(i)
        }
    }

    component Fade: Rectangle {
        y: 8
        width: 48
        height: 64
    }

    Fade {
        x: 0
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: strip.ground
            }
            GradientStop {
                position: 1
                color: Qt.alpha(strip.ground, 0)
            }
        }
    }
    Fade {
        x: parent.width - width
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: Qt.alpha(strip.ground, 0)
            }
            GradientStop {
                position: 1
                color: strip.ground
            }
        }
    }
}
