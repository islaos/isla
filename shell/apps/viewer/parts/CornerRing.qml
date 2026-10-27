// Rounds what it is dropped on: a ring of the surface's own colour just outside its parent's edge that hides the square corners, with no layer or mask, so a picture or a video under it costs nothing more per frame.
import QtQuick

// `ground` is the surface the rounded thing sits on (the well's `raised`
// around a fitted picture, the sheet around the well); `corner` its
// radius. The ring is `band` wide outside the edge and covers the
// corners as long as band >= 0.42 * corner; it must sit over the media
// and under anything drawn on it.
Rectangle {
    property real corner: 10
    property real band: 12
    property color ground

    anchors.fill: parent
    anchors.margins: -band
    radius: corner + band
    color: "transparent"
    border.width: band
    border.color: ground
    antialiasing: true
}
