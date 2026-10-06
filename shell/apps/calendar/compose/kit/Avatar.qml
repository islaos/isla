// A round initials avatar tinted by the person's name (the Calendar API has no pictures).
import QtQuick
import qs.services.state
import "../../core/dates.js" as Dates

Rectangle {
    id: avatar

    property string name
    property real size: 24
    readonly property real hue: Dates.hueOf(name || "?") / 360

    implicitWidth: size
    implicitHeight: size
    radius: size / 2
    color: Theme.mix(Theme.raised, Qt.hsla(hue, 0.5, 0.5, 1), Theme.dark ? 0.45 : 0.25)

    Text {
        anchors.centerIn: parent
        text: Dates.initials(avatar.name || "?")
        font.family: Theme.font
        font.pixelSize: Theme.fs(Math.round(avatar.size * 0.4))
        font.weight: Font.Bold
        font.letterSpacing: 0.3
        color: Theme.legibleTint(Qt.hsla(avatar.hue, 0.6, 0.5, 1), 4.5)
        renderType: Theme.textRendering
    }
}
