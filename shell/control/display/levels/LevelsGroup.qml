// Brightness and contrast of the picked monitor, with what it cannot do and a change it did not take.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.control.states
import qs.services.display
import qs.services.state

// `answering`: a level to show. Else the group says why: the monitors are
// being found, no ddcutil or helper, or no DDC/CI. A write or first read
// past 300 ms shows the loading bar.
Group {
    id: group

    required property var monitor
    property string name
    property bool basic: false
    property int focusIndex: -1
    readonly property bool answering: (monitor?.answers ?? false) && monitor.reading !== null
    readonly property var stopRows: [brightness, contrast].filter(row => row.present)
    readonly property int stops: stopRows.length
    readonly property bool dragging: brightness.dragging || contrast.dragging
    readonly property bool waiting: monitor !== null && monitor.answers && !monitor.broken && (monitor.busy || !monitor.store.scanned)
    property bool late: false
    readonly property string trouble: {
        if (!Ddc.ready || answering || waiting)
            return "";
        if (Ddc.helperLost)
            return qsTrId("display.levelsGroup.brightnessDoesNotAnswer");
        return Ddc.missing ? qsTrId("control.brightnessGroup.brightnessNeedsDdcutilWhichDid") : qsTrId("control.brightnessGroup.thisMonitorDoesNotAnswer");
    }

    function adjust(i, dir) {
        if (!stopRows[i])
            return false;
        stopRows[i].adjust(dir);
        return true;
    }

    onFocusIndexChanged: stopRows.forEach((row, i) => row.focused = i === focusIndex)
    onWaitingChanged: late = false

    Timer {
        running: group.waiting
        interval: 300
        onTriggered: group.late = true
    }

    ControlSlider {
        id: brightness

        present: group.answering
        glyph: Theme.glyph.brightness
        title: qsTrId("control.brightnessGroup.brightness")
        spoken: qsTrId("control.brightnessGroup.brightness2").arg(group.name)
        suffix: "%" // i18n: not text
        value: group.monitor?.value ?? 0
        onPicked: next => group.monitor.set(next)
    }

    MonitorRange {
        id: contrast

        monitor: group.monitor
        control: "contrast"
        glyph: Theme.glyph.contrast
        title: qsTrId("display.levelsGroup.contrast")
    }

    LoadingBar {
        x: 12
        width: parent.width - 24
        visible: group.late || !Ddc.ready
        label: Ddc.ready ? qsTrId("display.levelsGroup.readingTheMonitor") : qsTrId("control.brightnessGroup.findingMonitors")
    }

    ErrorLine {
        x: 12
        width: parent.width - 24
        topPadding: 8
        bottomPadding: 8
        text: group.monitor?.store.failed ? qsTrId("display.levelsGroup.didNotTakeTheChange") : ""
    }

    Hint {
        topPadding: 8
        text: group.basic ? qsTrId("display.levelsGroup.onlyBrightnessAndContrast") : group.trouble
    }
}
