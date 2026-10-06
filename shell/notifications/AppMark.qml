// The app on a banner's sender picture: its icon small on the corner, cut out by a ring of the pill's black.
import QtQuick
import qs.services.state

Rectangle {
    id: appMark

    // The app's icon URL; nothing shows while it is empty or loading.
    property string source

    visible: source !== "" && mark.status === Image.Ready
    width: 20
    height: 20
    radius: 7
    color: Theme.pill

    Image {
        id: mark

        anchors.centerIn: parent
        width: 16
        height: 16
        sourceSize.width: 16
        sourceSize.height: 16
        source: appMark.source
        asynchronous: true
    }
}
