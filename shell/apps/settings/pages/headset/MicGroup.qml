pragma ComponentBehavior: Bound

// The headset's microphone: the drawn voice, mute, noise reduction and sidetone, each only if it answers.
import QtQuick
import qs.apps.settings.pages.headset.wave
import qs.apps.settings.parts
import qs.control.display.levels
import qs.control.parts
import qs.services.state
import qs.ui.motion

Group {
    id: group

    required property var headset
    required property var keys

    readonly property bool hasMute: headset?.has("micMute") ?? false
    readonly property bool hasNoise: headset?.has("micNoiseReduction") ?? false
    readonly property bool hasSide: headset?.has("sidetone") ?? false
    readonly property bool muted: headset?.value("micMute", false) ?? false
    readonly property bool present: hasMute || hasNoise || hasSide
    readonly property var stopRows: [hasMute ? mute : null, hasNoise ? noise : null, hasSide ? side : null].filter(row => row !== null)
    readonly property var section: keys.group("mic", headset?.online ? stopRows.length : 0, 1, i => stopRows[i] === side || stopRows[i]?.flip(), (i, dir) => {
        if (stopRows[i] !== side)
            return false;
        side.adjust(dir);
        return true;
    })
    readonly property var at: stopRows[keys.indexIn("mic")] ?? null

    visible: present && progress > 0.001

    HoverHandler {
        id: hover
    }

    Caption {
        text: qsTrId("settings.headsetPage.microphone")
    }

    Loader {
        width: parent.width
        active: group.present
        sourceComponent: VoiceWave {
            muted: group.muted
            noiseCut: group.headset.value("micNoiseReduction", false)
            hears: group.hasSide
            sidetone: group.hasSide ? group.headset.value("sidetone", 0) / (group.headset.controls.sidetone.max || 1) : 0
            gate: group.gate
        }
    }

    readonly property MotionGate gate: MotionGate {
        item: group
        hovered: hover.hovered
        focused: group.at !== null
        watched: group.present ? [group.muted, group.headset?.value("micNoiseReduction"), group.headset?.value("sidetone")].join() : ""
    }

    SwitchRow {
        id: mute

        visible: group.hasMute
        glyph: group.muted ? Theme.glyph.microphoneOff : Theme.glyph.microphone
        glyphColor: group.muted ? Theme.danger : Theme.ink
        title: qsTrId("settings.headsetPage.muteMicrophone")
        sub: group.muted ? qsTrId("settings.headsetPage.muted") : qsTrId("settings.headsetPage.othersCanHearYou")
        checked: group.muted
        focused: group.at === mute
        onToggled: value => group.headset.set("micMute", value)
    }

    SwitchRow {
        id: noise

        visible: group.hasNoise
        glyph: Theme.glyph.voiceOff
        title: qsTrId("settings.headsetPage.noiseReduction")
        sub: qsTrId("settings.headsetPage.takesSteadyNoiseOut")
        checked: group.headset?.value("micNoiseReduction", false) ?? false
        focused: group.at === noise
        onToggled: value => group.headset.set("micNoiseReduction", value)
    }

    ControlSlider {
        id: side

        present: group.hasSide
        glyph: Theme.glyph.earHearing
        title: qsTrId("settings.headsetPage.sidetone")
        value: group.headset?.value("sidetone", 0) ?? 0
        from: group.headset?.controls.sidetone?.min ?? 0
        to: group.headset?.controls.sidetone?.max ?? 9
        stepped: true
        focused: group.at === side
        onPicked: next => group.headset.set("sidetone", next)
    }

    Hint {
        x: 48
        width: parent.width - 60
        visible: group.hasSide
        text: qsTrId("settings.headsetPage.howMuchOfYourOwn")
    }
}
