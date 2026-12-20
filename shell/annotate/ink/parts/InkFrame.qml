// Annotate's accent frame (HANDOFF): a frozen screen gets 3 px inside the monitor's edge; the image annotated or a crop, just outside its own.
import QtQuick
import qs.services.annotate
import qs.services.state

Rectangle {
    property bool fileMode: false
    property rect framed: Qt.rect(0, 0, 0, 0)
    property size room: Qt.size(0, 0)
    property bool shown: false
    readonly property bool outside: fileMode || Annotate.crop.width > 0

    x: outside ? framed.x - 3 : 0
    y: outside ? framed.y - 3 : 0
    width: outside ? framed.width + 6 : room.width
    height: outside ? framed.height + 6 : room.height
    visible: Annotate.stage !== "crop" && shown
    color: "transparent"
    border.width: 3
    border.color: Theme.accent
}
