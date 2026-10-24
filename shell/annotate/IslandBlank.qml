// A blank pointer over the whole island window while Annotate copies its monitor, wherever the pointer rests on the island (the pill, an open card), so a software cursor stays out of the copy; it takes no click and no hover otherwise.
import QtQuick

// Laid over the window's content (`parent` is its contentItem), above
// everything. Shown only while `active`: Qt Quick's frame-synchronous
// hover then finds it under a resting pointer and applies its cursor
// within a frame, before the two frames the copy waits for. It accepts
// no button, so a click goes to whatever is under it.
MouseArea {
    property bool active: false

    anchors.fill: parent
    z: 1e6
    visible: active
    hoverEnabled: true
    acceptedButtons: Qt.NoButton
    cursorShape: Qt.BlankCursor
}
