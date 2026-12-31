// A drawn voice, never a level meter: what others hear and what you hear of yourself. It does not open the microphone.
import QtQuick
import qs.services.state

// `sidetone` is 0..1, the "You hear" line's opacity; `hears` false drops
// that line. The bars move only while `gate` runs.
Column {
    id: wave

    property bool muted: false
    property bool noiseCut: false
    property bool hears: true
    property real sidetone: 0
    required property var gate

    width: parent ? parent.width : 0
    bottomPadding: 6
    spacing: 4

    Rectangle {
        x: 12
        width: parent.width - 24
        height: lines.height + 16
        radius: 14
        color: Theme.fill

        Accessible.role: Accessible.Graphic
        Accessible.name: qsTrId("settings.headsetPage.illustration")

        Column {
            id: lines

            x: 12
            y: 8
            width: parent.width - 24
            spacing: 4

            WaveLine {
                glyph: wave.muted ? Theme.glyph.microphoneOff : Theme.glyph.microphone
                title: qsTrId("settings.headsetPage.othersHear")
                color: wave.muted ? Theme.danger : Theme.accent
                muted: wave.muted
                noiseCut: wave.noiseCut
                gate: wave.gate
            }

            WaveLine {
                visible: wave.hears
                glyph: Theme.glyph.earHearing
                title: qsTrId("settings.headsetPage.youHear")
                color: wave.muted ? Theme.danger : Theme.ink
                level: wave.muted ? 0 : wave.sidetone
                muted: wave.muted
                noiseCut: wave.noiseCut
                gate: wave.gate
            }
        }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: qsTrId("settings.headsetPage.drawingNotYourMicrophone")
        font.family: Theme.font
        font.pixelSize: Theme.fs(10)
        color: Theme.inkFaint
        renderType: Theme.textRendering
    }
}
