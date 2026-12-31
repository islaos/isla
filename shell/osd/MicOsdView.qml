// Microphone OSD activity: the input level whenever the default source's volume changes, or "Microphone muted" with its name.
import QtQuick
import qs.pill
import qs.services.state
import qs.services.system
import qs.ui

// HANDOFF "OSDs": a 40 px pill, padding 0 20 0 16, 12 apart; the 18 px
// glyph, a 140 x 4 bar and the value (13 bold, 4.2 digits wide). Muted,
// the bar and value give way to "Microphone muted" and the device's name
// in dim, the glyph in danger; with no microphone at all, the crossed
// glyph dim and "No microphone". Shown 1.8 s from the last change (Osd).
Activity {
    id: osd

    required property string screenName

    readonly property bool none: !SystemStatus.micReady
    readonly property bool muted: SystemStatus.micMuted
    readonly property bool level: !none && !muted

    name: "mic" // i18n: not text
    priority: 40
    wanted: Osd.kind === "mic" && Osd.screen === screenName
    radius: implicitHeight / 2
    implicitWidth: 16 + row.implicitWidth + 20
    implicitHeight: 40

    Spring {
        id: fill

        target: Math.min(1, SystemStatus.micVolume)
        response: 0.3
        dampingFraction: 0.86
        epsilon: 0.001
        window: osd.Window.window
    }

    Reveal {
        anchors.fill: parent
        shown: osd.shown
        delay: 80
        fromScale: 0.92

        Row {
            id: row

            x: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Glyph {
                anchors.verticalCenter: parent.verticalCenter
                size: 18
                color: osd.muted ? Theme.danger : osd.none ? Theme.inkDim : Theme.ink
                text: osd.level ? Theme.glyph.microphone : Theme.glyph.microphoneOff
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                visible: osd.level
                width: 140
                height: 4
                radius: 2
                color: Theme.fillHover

                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, fill.value))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.ink
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: osd.level
                width: Math.ceil(digits.advanceWidth * 4.2)
                horizontalAlignment: Text.AlignRight
                text: Math.round(SystemStatus.micVolume * 100) + "%"
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                font.features: {
                    "tnum": 1
                }
                color: Theme.ink
                renderType: Theme.textRendering
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: !osd.level
                text: osd.none ? qsTrId("osd.micOsdView.noMicrophone") : qsTrId("osd.micOsdView.microphoneMuted")
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                font.weight: Font.Bold
                color: Theme.ink
                renderType: Theme.textRendering
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: osd.muted
                text: SystemStatus.micName
                font.family: Theme.font
                font.pixelSize: Theme.fs(12)
                color: Theme.inkDim
                renderType: Theme.textRendering
            }
        }
    }

    // One tabular digit's width at the value's size, for its 4.2 ch box.
    TextMetrics {
        id: digits

        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        font.weight: Font.Bold
        text: "0"
    }
}
