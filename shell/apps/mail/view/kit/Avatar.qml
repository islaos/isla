// A round initials avatar tinted by the person's address (mail carries no pictures).
import QtQuick
import qs.services.state
import "../mail-format.js" as F

Rectangle {
    id: avatar

    // A Person {name, email}.
    property var person: null
    property real size: 32
    readonly property real hue: F.hueOf(person ? (person.email || person.name) : "?") / 360

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: Theme.mix(Theme.raised, Qt.hsla(hue, 0.5, 0.5, 1), Theme.dark ? 0.45 : 0.25)

    Text {
        anchors.centerIn: parent
        text: F.initials(F.name(avatar.person))
        textFormat: Text.PlainText
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(avatar.size * 0.38))
        font.weight: Font.Bold
        color: Theme.legibleTint(Qt.hsla(avatar.hue, 0.6, 0.5, 1), 4.5)
        renderType: Theme.textRendering
    }
}
