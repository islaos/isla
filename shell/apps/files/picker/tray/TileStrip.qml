pragma ComponentBehavior: Bound
// The picker tray's strip: one row of big square tiles, scrolled sideways by the wheel.
import QtQuick

ListView {
    id: strip

    required property TrayController controller
    required property real factor
    // Whether the tray has the keyboard, for the cursor ring.
    required property bool trayFocused
    readonly property real tile: Math.round(124 * factor)

    // A tile was clicked; the tray takes the keyboard back.
    signal focusRequested

    height: tile
    leftMargin: Math.round(20 * factor)
    rightMargin: Math.round(20 * factor)
    orientation: ListView.Horizontal
    spacing: Math.round(8 * factor)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: tile * 4
    model: controller.entries
    highlightFollowsCurrentItem: false

    // Wheel scrolls the strip sideways.
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse
        onWheel: event => {
            const least = strip.originX - strip.leftMargin;
            const most = Math.max(least, strip.originX + strip.contentWidth + strip.rightMargin - strip.width);
            strip.contentX = Math.max(least, Math.min(most, strip.contentX - event.angleDelta.y - event.angleDelta.x));
        }
    }

    delegate: TrayTile {
        width: strip.tile
        height: strip.tile
        controller: strip.controller
        factor: strip.factor
        trayFocused: strip.trayFocused
        onFocusRequested: strip.focusRequested()
    }
}
