pragma ComponentBehavior: Bound

// The attendees' initials discs (mock .c-avs): up to `max` others in a 2 px black ring, 6 px over each other, then "+N".
import QtQuick
import qs.services.state
import "people/people.js" as People

// The Calendar API has no pictures, so each disc is the initials on the
// name's hue (hsl(h, 32%, 30%), text hsl(h, 70%, 88%)), 0.4 of the size,
// bold. Me (attendees[].self) is left out.
Row {
    id: faces

    property var event: null
    property int max: 4
    property real size: 22

    readonly property var people: People.others(event)
    readonly property int more: Math.max(0, people.length - max)

    // The 2 px rings overhang; discs overlap by 6 px.
    spacing: -6 - 4
    leftPadding: 2

    Repeater {
        model: faces.people.slice(0, faces.max)

        delegate: Disc {
            required property var modelData

            hue: People.hueOf(modelData.name || modelData.email || "")
            text: People.initials(modelData.name || modelData.email || "")
        }
    }

    Disc {
        visible: faces.more > 0
        hue: -1
        text: "+" + faces.more
    }

    component Disc: Rectangle {
        id: disc

        property int hue: 0
        property string text
        // The name's hue, made legible for the active theme.
        readonly property color tone: Theme.legibleTint(Qt.hsla(Math.max(0, hue) / 360, 0.6, 0.6, 1), 3)

        width: faces.size + 4
        height: width
        radius: width / 2
        color: Theme.sheet

        Rectangle {
            anchors.centerIn: parent
            width: faces.size
            height: faces.size
            radius: faces.size / 2
            color: disc.hue < 0 ? Theme.raisedHigh : Theme.mix(Theme.sheet, disc.tone, 0.3)

            CalText {
                anchors.centerIn: parent
                // Larger text stays inside the disc.
                scale: Math.min(1, (faces.size - 4) / Math.max(1, implicitWidth))
                size: Math.round(faces.size * 0.4)
                bold: true
                color: disc.hue < 0 ? Theme.inkDim : Theme.legibleTint(disc.tone, 4.5)
                text: disc.text
            }
        }
    }
}
