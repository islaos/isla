// A row not loaded yet: the shape of a song row (art, title and subtitle bars, meta) in quiet bones, still while its page loads.
import QtQuick
import qs.services.state

// 48 tall, like SkeletonRows' bones (fill) but without the sweep: thousands may
// pass under a fast drag, and none should animate. `index` varies the bar
// widths so a run of them does not read as a grid.
Item {
    id: bone

    property int index: 0

    height: 48
    opacity: 0.8

    Rectangle {
        x: 8
        y: 4
        width: 40
        height: 40
        radius: 8
        color: Theme.fill
    }
    Rectangle {
        x: 60
        y: 11.5
        width: 120 + (bone.index * 47) % 140
        height: 10
        radius: 5
        color: Theme.fill
    }
    Rectangle {
        x: 60
        y: 28.5
        width: 70 + (bone.index * 31) % 80
        height: 8
        radius: 4
        color: Theme.fill
    }
    Rectangle {
        x: parent.width - width - 10
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 8
        radius: 4
        color: Theme.fill
    }
}
