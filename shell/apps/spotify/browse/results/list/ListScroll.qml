// Scroll input of the result pane: the mouse wheel, the fast-scroll bar and the fades at a cut edge.
import QtQuick
import qs.ui.scroll
import qs.apps.spotify.browse.results
import qs.apps.spotify.browse.results.kit

Item {
    id: scroller

    required property ResultList pane
    // The spring the content follows (its target is the wanted offset).
    required property var spring
    required property bool shown
    readonly property alias dragging: bar.dragging

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            if (scroller.pane.total <= scroller.pane.height)
                return;
            const d = event.pixelDelta.y !== 0 ? -event.pixelDelta.y * 2 : -event.angleDelta.y / 120 * 96;
            scroller.pane.scrollTo(scroller.spring.target + d);
        }
    }

    EdgeFades {
        anchors.fill: parent
        shown: scroller.shown
        atStart: scroller.pane.window ? scroller.pane.window.atStart : true
        atEnd: scroller.pane.window ? scroller.pane.window.atEnd : true
    }

    FastScroll {
        id: bar

        anchors.right: parent.right
        height: parent.height
        visible: scroller.shown && range > 1
        source: scroller.spring
        contentHeight: scroller.pane.total
        viewport: scroller.pane.height
        key: scroller.pane.window ? scroller.pane.window.key : ""
        onSeekOffset: offset => scroller.pane.scrollTo(offset, true)
    }
}
