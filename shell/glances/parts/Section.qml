// One revealed block of a glance card: keeps its layout slot while its content fades in and out.
import QtQuick
import qs.ui

// Children go into a Reveal (from scale 0.97 by default, the card
// stagger) that fills this item; the item itself stays visible, so a
// Column keeps the card's height while the content is still hidden or
// already leaving.
Item {
    id: section

    property bool shown: false
    property int delay: 60
    property real fromScale: 0.97
    default property alias content: reveal.data

    width: parent ? parent.width : 0
    implicitHeight: reveal.childrenRect.height

    Reveal {
        id: reveal

        anchors.fill: parent
        shown: section.shown
        delay: section.delay
        fromScale: section.fromScale
    }
}
