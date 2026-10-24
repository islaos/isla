pragma ComponentBehavior: Bound

// The Control center's "In use" group: one row per app recording a microphone, since when, and a button that mutes the microphone for every app.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.state
import qs.ui

// HANDOFF "In use group": its page shows it only while something records
// a microphone (Captures follows PipeWire's lists, no polling); a 1 px
// `attentionTint` ring, the label "In use", and per app a static row:
// `microphone` in `attention`, "{app} is using the microphone", "Since
// 13:52", and a small "Mute" (or "Unmute"). Mute mutes every source an
// app in the list reads (each may record a different microphone), never
// one app's capture alone: an app whose own capture went silent would
// still look like it was listening. The toast "Microphone muted for every
// app" shows only once all of them are muted; with none linked yet the
// button does nothing. Each row's mark reads its own sources. Camera and
// screen share join with the in-use indicators slice.
Group {
    id: group

    required property var view
    // The hub keys' focused row, -1 for none.
    property int focusIndex: -1
    readonly property var streams: Captures.streams

    // The Mute button, and Enter on a row.
    function toggleMic() {
        if (Captures.toggleMute() === "muted")
            view.toast("Microphone muted for every app");
    }

    ring: Theme.attentionTint

    Caption {
        text: "In use"
    }

    Repeater {
        model: group.streams

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            // Its own sources, as Captures last resolved them.
            readonly property var sources: Captures.sourcesById[modelData.id] ?? []
            readonly property bool muted: sources.length > 0 && sources.every(s => s.audio && s.audio.muted)

            width: parent.width
            implicitHeight: 52

            Glyph {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                size: 20
                color: Theme.attention
                text: row.muted ? Theme.glyph.microphoneOff : Theme.glyph.microphone
            }

            Column {
                x: 48
                anchors.verticalCenter: parent.verticalCenter
                width: mute.x - 12 - x
                spacing: 4

                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: Audio.appName(row.modelData) + " is using the microphone"
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(14)
                    font.weight: Font.Bold
                    color: Theme.ink
                    renderType: Theme.textRendering
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: "Since " + Captures.sinceOf(row.modelData)
                    font.family: Theme.font
                    font.pixelSize: Theme.fs(12)
                    color: Theme.inkDim
                    renderType: Theme.textRendering
                }
            }

            PillButton {
                id: mute

                anchors.right: parent.right
                anchors.rightMargin: 12
                small: true
                anchors.verticalCenter: parent.verticalCenter
                // The button acts on every source in use, so its word does too.
                text: Captures.allMuted ? "Unmute" : "Mute"
                focused: group.focusIndex === row.index
                onClicked: group.toggleMic()
            }
        }
    }
}
