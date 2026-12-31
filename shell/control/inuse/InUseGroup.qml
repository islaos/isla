pragma ComponentBehavior: Bound

// The Control center's "In use" group: a row per app recording a microphone (with Mute), using a camera or sharing the screen, each since when.
import QtQuick
import qs.control.parts
import qs.services.audio
import qs.services.privacy
import qs.services.state
import "../../services/privacy/apps.js" as Apps

// HANDOFF "In use group": its page shows it only while something uses
// the microphone, a camera or the screen (Captures and InUse follow
// PipeWire and isla-system's camera watch, no polling); a 1 px
// `attentionTint` ring, the label "In use", then the microphone rows, the
// camera rows and the screen share rows, each a static UseRow:
// - "{app} is using the microphone", `microphone` in `attention`, and a
//   small "Mute" (or "Unmute"). Mute mutes every source an app in the
//   list reads (each may record a different microphone), never one app's
//   capture alone: an app whose own capture went silent would still look
//   like it was listening. The toast "Microphone muted for every app"
//   shows only once all of them are muted; with none linked yet the
//   button does nothing. Each row's mark reads its own sources.
// - "{app} is using the camera", `camera` in `success`. No button: no
//   service stops one app's camera.
// - "{app} is sharing your screen", `monitorShare` in `accent`. No Stop:
//   xdg-desktop-portal-hyprland (1.4) has no way to end a share cleanly
//   from outside. Its session's Close is meant for the portal frontend
//   and emits no Closed, so the app's portal session would stay open
//   with its stream gone, as it would if Isla destroyed the PipeWire
//   node; only the app can stop its share.
// Every row says "Since 13:52" and nothing else: no window, screen or
// content. App names are the apps' own, so each is made safe to show
// and isolated in its sentence (services/privacy/apps.js).
Group {
    id: group

    required property var view
    // The hub keys' focused row (only the microphone rows take a stop),
    // -1 for none.
    property int focusIndex: -1
    readonly property var streams: Captures.streams

    // The Mute button, and Enter on a microphone row.
    function toggleMic() {
        if (Captures.toggleMute() === "muted")
            view.toast(qsTrId("control.inUseGroup.microphoneMutedForEveryApp"));
    }

    ring: Theme.attentionTint

    Caption {
        text: qsTrId("control.inUseGroup.inUse")
    }

    Repeater {
        model: group.streams

        delegate: UseRow {
            id: mic

            required property var modelData
            required property int index
            // Its own sources, as Captures last resolved them.
            readonly property var sources: Captures.sourcesById[modelData.id] ?? []
            readonly property bool muted: sources.length > 0 && sources.every(s => s.audio && s.audio.muted)

            glyph: muted ? Theme.glyph.microphoneOff : Theme.glyph.microphone
            tint: Theme.attention
            title: qsTrId("control.inUseGroup.isUsingTheMicrophone").arg(Apps.isolate(Audio.appName(modelData)))
            sub: qsTrId("control.inUseGroup.since").arg(Captures.sinceOf(modelData))

            PillButton {
                small: true
                // The button acts on every source in use, so its word does too.
                text: Captures.allMuted ? qsTrId("control.inUseGroup.unmute") : qsTrId("control.inUseGroup.mute")
                focused: group.focusIndex === mic.index
                onClicked: group.toggleMic()
            }
        }
    }

    Repeater {
        model: InUse.cameras

        delegate: UseRow {
            required property var modelData

            glyph: Theme.glyph.camera
            tint: Theme.success
            title: qsTrId("control.inUseGroup.isUsingTheCamera").arg(Apps.isolate(modelData.app))
            sub: qsTrId("control.inUseGroup.since").arg(InUse.sinceText(modelData.since))
        }
    }

    Repeater {
        model: InUse.screens

        delegate: UseRow {
            required property var modelData

            glyph: Theme.glyph.monitorShare
            tint: Theme.accent
            title: qsTrId("control.inUseGroup.isSharingYourScreen").arg(Apps.isolate(modelData.app))
            sub: qsTrId("control.inUseGroup.since").arg(InUse.sinceText(modelData.since))
        }
    }
}
