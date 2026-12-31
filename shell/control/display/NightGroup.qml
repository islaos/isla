// The Display page's night light group: the switch with its state line, the warmth slider (warmer to the right), the schedule and its hint or times.
import QtQuick
import qs.control.states
import qs.control.parts
import qs.services.display
import qs.services.state
import qs.settings

// HANDOFF "Slice 5" group 2: a 1 px `warningTint` ring and the glyph in
// `warning` while on. Warmth runs 6500 K at the left to 3200 K at the
// right. Under the schedule: Manual's note, Sunset to sunrise's times and
// place, or Custom's From and To. Keyboard stops: the switch, the warmth
// slider, the schedule (Left and Right choose), then Sunset to sunrise's
// Change location link, or Custom's two fields (Left and Right move them
// 15 min, Enter types).
Group {
    id: group

    required property var view
    // The hub keys' focused stop, -1 for none.
    property int focusIndex: -1

    readonly property bool custom: NightLight.schedule === "custom"
    readonly property int stops: custom ? 5 : NightLight.schedule === "sun" ? 4 : 3
    readonly property var options: [["manual", qsTrId("control.nightGroup.manual")], ["sun", qsTrId("control.nightGroup.sunsetToSunrise")], ["custom", qsTrId("control.nightGroup.custom")]]

    function activate(i) {
        if (i === 0)
            NightLight.toggle();
        else if (custom && (i === 3 || i === 4))
            times.edit(i - 3);
        else if (i === 3)
            times.openLocation();
    }

    function adjust(i, dir) {
        if (i === 1)
            warmth.step(dir);
        else if (i === 2)
            schedule.move(dir);
        else if (custom && (i === 3 || i === 4))
            times.step(i - 3, dir);
        else
            return false;
        return true;
    }

    // The Settings app's "All monitors" above the group.
    property string heading

    ring: NightLight.active ? Theme.warningTint : "transparent"

    Caption {
        visible: text !== ""
        text: group.heading
    }

    SwitchRow {
        glyph: Theme.glyph.sunThermometer
        glyphColor: NightLight.active ? Theme.warning : Theme.ink
        title: qsTrId("control.nightGroup.nightLight")
        sub: NightLight.stateLine
        checked: NightLight.active
        focused: group.focusIndex === 0
        onToggled: value => NightLight.setOn(value)
    }

    ErrorLine {
        x: 48
        width: parent.width - 60
        bottomPadding: 8
        text: !NightLight.failed ? "" : NightLight.failure === "another" ? qsTrId("control.nightGroup.anotherNightLightIsRunning") : NightLight.failure === "missing" ? qsTrId("control.nightGroup.nightLightNeedsHyprsunsetWhich") : qsTrId("control.nightGroup.nightLightStoppedHyprsunsetQuit")
    }

    SliderRow {
        id: warmth

        pressable: false
        glyph: Theme.glyph.thermometer
        buttonLabel: qsTrId("control.nightGroup.warmth")
        sliderLabel: qsTrId("control.nightGroup.warmth")
        value: (NightLight.coolest - NightLight.warmth) / (NightLight.coolest - NightLight.warmest)
        valueText: NightLight.warmth + " K" // i18n: not text
        focusedPart: group.focusIndex === 1 ? "slider" : ""
        onMoved: v => NightLight.setWarmth(NightLight.coolest - v * (NightLight.coolest - NightLight.warmest))
    }

    InfoRow {
        title: qsTrId("control.nightGroup.schedule")
        wraps: true

        Segmented {
            id: schedule

            options: group.options
            current: NightLight.schedule
            label: qsTrId("control.nightGroup.schedule")
            activeFocusOnTab: false
            focused: group.focusIndex === 2
            onPicked: value => NightLight.setSchedule(value)
        }
    }

    ScheduleDetail {
        id: times

        view: group.view
        focusIndex: group.focusIndex - 3
    }
}
