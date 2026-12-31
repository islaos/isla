// The icon disc of a device row: the device type's glyph, the accent laid over it while active.
import QtQuick
import qs.apps.spotify
import qs.apps.spotify.kit
import qs.services.state
import qs.ui
import qs.ui.motion

Rectangle {
    id: disc

    property bool active: false
    property string type: ""

    x: 6
    anchors.verticalCenter: parent.verticalCenter
    width: 36
    height: 36
    radius: 18
    color: Theme.fill

    // Active: the accent laid over the disc.
    HoverFill {
        anchors.fill: parent
        radius: parent.radius
        color: Theme.accent
        on: disc.active
        duration: 160
    }

    Glyph {
        anchors.centerIn: parent
        size: 17
        color: disc.active ? Theme.inkOnAccent : Theme.ink
        text: disc.type === "TV" ? Icons.television : Icons.forDevice(disc.type) // i18n: not text
    }
}
