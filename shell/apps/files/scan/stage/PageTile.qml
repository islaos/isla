// One scanned page in the scan view's strip: a thumbnail with its number; a click shows it large.
import QtQuick
import qs.services.state

Rectangle {
    id: pageTile

    // {"page", "image"} from the session.
    required property var modelData
    required property int index
    required property bool shown

    signal picked(int index)

    width: 70
    height: 92
    radius: 10
    color: Theme.fill
    border.width: shown ? 2 : 0
    border.color: Theme.accent

    Image {
        anchors.fill: parent
        anchors.margins: 5
        source: "file://" + pageTile.modelData.image
        sourceSize.height: 180
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }

    // Over the page's image: a black chip with white text in both modes.
    Rectangle {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 4
        width: 20
        height: 18
        radius: 6
        color: Qt.alpha("#000000", 0.65)

        Text {
            anchors.centerIn: parent
            text: pageTile.index + 1
            font.family: Theme.font
            font.pixelSize: Theme.fs(11)
            font.weight: Font.Bold
            color: "#ffffff"
            renderType: Theme.textRendering
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: pageTile.picked(pageTile.index)
    }
}
