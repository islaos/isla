pragma ComponentBehavior: Bound

// The Display page's brightness group: per monitor its name and mode (and the safe mode hint when its EDID was lost), then its DDC/CI slider, disabled where the monitor does not answer.
import QtQuick
import qs.control.display.monitor
import qs.control.states
import qs.control.parts
import qs.services.display
import qs.services.state

// HANDOFF "Slice 5" group 1 and "Slice 7". A monitor's slider shows the
// level Isla asked for at once; the DDC write follows behind it (Ddc). A
// monitor that does not answer keeps its row, its slider faded and out of
// the keys, its line saying why. Until a monitor's level is read its
// slider is faded and takes no pointer (0% is a real level, so an unread
// one never shows or writes as 0); the keys step it once the read lands. While the first detect runs, the loading
// bar stands where the sliders will be; without ddcutil the group says so.
// Keyboard stops: one per answering monitor's slider.
Group {
    id: group

    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1
    // A lost monitor's hint under its row; off in the Settings app, whose
    // Displays says it with its resolution.
    property bool lostHint: true

    readonly property var monitors: Screens.list.map(s => ({
                screen: s,
                ddc: Ddc.monitors.find(m => m.name === s.name) ?? null
            }))
    readonly property var stops: monitors.filter(m => m.ddc && m.ddc.available)
    readonly property bool loading: !Ddc.ready

    function adjust(i, dir) {
        const m = stops[i];
        if (!m)
            return false;
        m.ddc.step(dir);
        return true;
    }

    Caption {
        text: qsTrId("control.brightnessGroup.brightnessPerMonitorOverDdc")
    }

    // A lost monitor's row and hint while the monitors' rows are not up
    // (the first detect, or no ddcutil): the hint never waits on DDC/CI.
    Repeater {
        model: group.lostHint && !(Ddc.ready && !Ddc.missing) ? Screens.list.filter(s => s.lost !== "") : []

        delegate: Column {
            id: alone

            required property var modelData

            width: parent.width

            InfoRow {
                glyph: Theme.glyph.monitor
                title: alone.modelData.label
                sub: alone.modelData.sub
            }

            ModeHint {
                mode: alone.modelData.lost
            }
        }
    }

    LoadingBar {
        x: 12
        label: qsTrId("control.brightnessGroup.findingMonitors")
        width: parent.width - 24
        visible: group.loading
    }

    Item {
        width: parent.width
        height: 12
        visible: group.loading
    }

    Text {
        x: 12
        width: parent.width - 24
        visible: Ddc.ready && Ddc.missing
        topPadding: 8
        bottomPadding: 12
        wrapMode: Text.WordWrap
        lineHeight: 1.5
        text: qsTrId("control.brightnessGroup.brightnessNeedsDdcutilWhichDid")
        font.family: Theme.font
        font.pixelSize: Theme.fs(13)
        color: Theme.inkDim
        renderType: Theme.textRendering
    }

    Repeater {
        model: Ddc.ready && !Ddc.missing ? group.monitors : []

        delegate: Column {
            id: entry

            required property var modelData
            readonly property var ddc: modelData.ddc
            readonly property bool available: ddc !== null && ddc.available

            width: parent.width

            MonitorName {
                title: entry.modelData.screen.label
                sub: entry.available ? entry.modelData.screen.sub : qsTrId("control.brightnessGroup.thisMonitorDoesNotAnswer")
            }

            ModeHint {
                visible: group.lostHint && entry.modelData.screen.lost !== ""
                mode: entry.modelData.screen.lost
            }

            SliderRow {
                enabled: entry.available
                opacity: entry.available ? 1 : 0.34
                pressable: false
                sliderEnabled: entry.ddc !== null && entry.ddc.known
                glyph: Theme.glyph.brightness
                buttonLabel: qsTrId("control.brightnessGroup.brightness")
                sliderLabel: qsTrId("control.brightnessGroup.brightness2").arg(entry.modelData.screen.label)
                value: entry.ddc && entry.ddc.known ? entry.ddc.value / 100 : 0
                valueText: entry.ddc && entry.ddc.known ? entry.ddc.value + "%" : ""
                focusedPart: entry.available && group.focusIndex >= 0 && group.stops[group.focusIndex]?.screen.name === entry.modelData.screen.name ? "slider" : ""
                onMoved: v => entry.ddc.set(v * 100)
            }
        }
    }
}
