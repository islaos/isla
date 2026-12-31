// Capture's audio pick for a recording: the source's glyph and name, as wide as its longest choice so picking one never moves the bar.
import QtQuick
import qs.control.parts
import qs.services.recorder
import qs.services.state

PillButton {
    id: audio

    readonly property var audioNames: ({
            none: qsTrId("capture.captureAudio.noSound"),
            mic: qsTrId("capture.captureAudio.microphone"),
            system: qsTrId("capture.captureAudio.systemAudio"),
            both: qsTrId("capture.captureAudio.systemAudioAndMic")
        })
    readonly property var audioGlyphs: ({
            none: Theme.glyph.volumeOff,
            mic: Theme.glyph.microphone,
            system: Theme.glyph.volumeHigh,
            both: Theme.glyph.speakerMic
        })

    // Two glyphs, the label, the chevron.
    width: Math.ceil(longest.advanceWidth) + 32 + 8 + 8 + 16 + 24
    small: true
    glyph: audioGlyphs[Recorder.audio] ?? Theme.glyph.volumeHigh
    trailing: Theme.glyph.chevronDown
    text: audioNames[Recorder.audio] ?? ""

    TextMetrics {
        id: longest

        font.family: Theme.font
        font.pixelSize: Theme.fs(12)
        font.weight: Font.Bold
        text: audio.audioNames.both
    }
}
