// The pointer's intent on the folder strip: it rests on the well's foot 400 ms before the strip opens, and leaves it and the strip 400 ms before it closes.
import QtQuick

Item {
    id: intent

    property bool hover: false
    property bool wanted: false

    onHoverChanged: rest.restart()

    Timer {
        id: rest

        interval: 400
        onTriggered: intent.wanted = intent.hover
    }
}
