pragma ComponentBehavior: Bound

// Overlapping round pictures of who accepted a meeting, each in a 2 px ring of the surface under it, 6 px over the last.
import QtQuick
import qs.apps.slack.calls
import qs.services.state

// Mock .f-avs: initials until a picture loads (CallAvatar), at most `max`;
// `ring` is the surface they sit on (the raised group in a card, the
// resting pill in a row).
Row {
    id: avatars

    property var people: []
    property real size: 22
    property int max: 3
    property color ring: Theme.raised

    // 6 px overlap between pictures, past their 2 px rings.
    spacing: -10

    Repeater {
        model: avatars.people.slice(0, avatars.max)

        delegate: Rectangle {
            required property var modelData

            width: avatars.size + 4
            height: width
            radius: width / 2
            color: avatars.ring

            CallAvatar {
                anchors.centerIn: parent
                person: parent.modelData
                size: avatars.size
            }
        }
    }
}
