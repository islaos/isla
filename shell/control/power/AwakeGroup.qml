// The Power page's Keep awake group: its switch with the time left, and while on, how long it lasts (30 min, 1 h, 2 h, until turned off).
import QtQuick
import qs.control.parts
import qs.services.power
import qs.services.state
import qs.settings
import "../../services/power/power.js" as Words

// HANDOFF "Slice 4": the `coffee` row (accent while on), "No lock and no
// monitors off for 52 more minutes", or while off "Off: the screen locks
// after 10 min idle" (isla-idle's Lock after, IdleSettings; just "Off"
// while another locker locks or it is Never), the
// switch; on, a "For" row with the durations. The time left
// ticks only while the page shows it (AwakeLeft). Keyboard: the switch,
// then the durations (Left and Right move them).
Group {
    id: group

    property int focusIndex: -1
    property bool live: false
    readonly property int stops: KeepAwake.on ? 2 : 1

    function activate(i) {
        if (i === 0)
            KeepAwake.toggle();
    }

    function adjust(i, dir) {
        if (i !== 1)
            return false;
        durations.move(dir);
        return true;
    }

    AwakeLeft {
        id: left

        active: group.live
    }

    SwitchRow {
        glyph: Theme.glyph.coffee
        glyphColor: KeepAwake.on ? Theme.accent : Theme.ink
        title: qsTrId("control.awakeGroup.keepAwake")
        sub: KeepAwake.on ? Words.awakeLine(left.minutes) : Words.awakeOffLine(Session.islaLocker !== "" ? IdleSettings.lockAfter : 0)
        checked: KeepAwake.on
        focused: group.focusIndex === 0
        onToggled: value => value ? KeepAwake.enable() : KeepAwake.disable()
    }

    Item {
        width: parent.width
        height: 52
        visible: KeepAwake.on

        Text {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            //: Header of a row of durations: "keep awake for"
            text: qsTrId("control.awakeGroup.for")
            font.family: Theme.font
            font.pixelSize: Theme.fs(14)
            font.weight: Font.Bold
            color: Theme.ink
            renderType: Theme.textRendering
        }

        Segmented {
            id: durations

            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            activeFocusOnTab: false
            label: qsTrId("control.awakeGroup.keepAwakeFor")
            options: [[30, qsTrId("control.awakeGroup.30Min")], [60, qsTrId("control.awakeGroup.h").arg(1)], [120, qsTrId("control.awakeGroup.h").arg(2)], [0, qsTrId("control.awakeGroup.untilITurnItOff")]]
            current: KeepAwake.minutes
            focused: group.focusIndex === 1
            onPicked: value => KeepAwake.choose(value)
        }
    }
}
