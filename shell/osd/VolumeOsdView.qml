// Volume OSD activity: a level meter whenever the default sink's volume or mute changes.
import QtQuick
import qs.pill
import qs.services.state
import qs.services.system
import qs.ui

// The volume OSD: the pill stretches into a level meter whenever the
// default sink's volume or mute changes, from any source, and tucks back
// in shortly after the last change.
Activity {
    id: osd

    required property string screenName

    readonly property real level: SystemStatus.muted ? 0 : Math.min(1, SystemStatus.volume)

    name: "volume"
    priority: 40
    wanted: Osd.kind === "volume" && Osd.screen === screenName
    radius: implicitHeight / 2
    implicitWidth: 300
    implicitHeight: 40

    Spring {
        id: fill

        target: osd.level
        response: 0.3
        dampingFraction: 0.86
        epsilon: 0.001
    }

    Reveal {
        anchors.fill: parent
        shown: osd.shown
        delay: 80
        fromScale: 0.92

        Glyph {
            id: glyph

            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 18
            size: 17
            color: SystemStatus.muted ? Theme.inkDim : Theme.ink
            text: SystemStatus.volumeGlyph
        }

        Rectangle {
            id: track

            x: glyph.x + glyph.width + 12
            width: percent.x - x - 12
            anchors.verticalCenter: parent.verticalCenter
            height: 6
            radius: 3
            color: Theme.fillHover

            Rectangle {
                width: Math.max(fill.value > 0.002 ? track.height : 0, track.width * Math.min(1, Math.max(0, fill.value)))
                height: parent.height
                radius: parent.radius
                color: SystemStatus.muted ? Theme.inkFaint : Theme.ink
            }
        }

        Text {
            id: percent

            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            text: SystemStatus.muted ? "Muted" : Math.round(SystemStatus.volume * 100) + "%"
            font.family: Theme.font
            font.pixelSize: Theme.fs(13)
            font.weight: Font.Bold
            font.features: { "tnum": 1 }
            color: SystemStatus.muted ? Theme.inkDim : Theme.ink
            renderType: Theme.textRendering
        }
    }

    // Only while the meter is up: hidden, it would take the pill's wheel.
    VolumeWheel {
        enabled: osd.shown
    }
}
