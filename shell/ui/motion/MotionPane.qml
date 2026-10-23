// A MotionArea behind a list's rows, so hover over its gaps (headers, separators, disabled rows) still records where the pointer is.
import QtQuick

// Without it the last sighting goes stale while the pointer rests off the
// rows, and the first row a scroll slides under it would read as a move.
// Hover reaches it only where no row's area takes it first.
MotionArea {
    anchors.fill: parent
    z: -1
    acceptedButtons: Qt.NoButton
}
