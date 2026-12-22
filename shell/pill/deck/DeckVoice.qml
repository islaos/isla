// The island's screen reader face: a focusable group with a polite live region that announces every deck.say().
import QtQuick
import qs.services.state

// Gestures SPEC 7: placed over the pill body by IslaWindow. Each say() is
// announced politely (Qt Accessible.announce, repeats included), and the
// last line stays readable as the group's description and in a static
// text child. The 2 px accent ring (2 px out) shows only while the group
// holds keyboard focus.
Item {
    id: voice

    required property var deck
    // The island's shape: the voice group covers its body.
    required property var shape
    property real radius: shape.radius
    x: shape.x + shape.shoulder
    width: shape.bodyWidth
    height: shape.bodyHeight

    Accessible.role: Accessible.Grouping
    Accessible.name: "Isla" // i18n: not text
    Accessible.description: deck.announcement
    Accessible.focusable: true

    function speak(text: string) {
        Accessible.announce(text);
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        visible: voice.activeFocus
        radius: voice.radius + 2
        color: "transparent"
        border.width: 2
        border.color: Theme.accent
    }

    Text {
        width: 1
        height: 1
        clip: true
        opacity: 0
        text: voice.deck.announcement
        Accessible.role: Accessible.StaticText
        Accessible.name: voice.deck.announcement
    }

    Connections {
        target: voice.deck

        function onSpoke(text) {
            voice.speak(text);
        }
    }
}
