// The app on a sender picture: its icon small on the corner, cut out by a ring of the surface under it.
import QtQuick
import qs.services.state

Rectangle {
    id: appMark

    // The app's icon URL; nothing shows while it is empty or loading.
    property string source
    // Size multiplier (Theme.notice on the banner and the glance row): 20
    // px with a 16 px icon at 1.
    property real k: 1
    readonly property int iconSize: Math.round(16 * k)

    visible: source !== "" && mark.status === Image.Ready
    width: Math.round(20 * k)
    height: width
    radius: Math.round(7 * k)
    // The ring's color: the surface the picture sits on (the resting pill
    // in a glance row; a view sets its own).
    color: Theme.rest

    Image {
        id: mark

        anchors.centerIn: parent
        width: appMark.iconSize
        height: appMark.iconSize
        // At the screen's pixels under the island's scale (Theme.ui).
        sourceSize.width: Math.ceil(appMark.iconSize * Theme.ui)
        sourceSize.height: Math.ceil(appMark.iconSize * Theme.ui)
        source: appMark.source
        asynchronous: true
    }
}
