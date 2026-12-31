pragma ComponentBehavior: Bound

// The Focus page's time off: a last day (typed, or moved a day at a time) and Take time off, which lifts the whole block through it; while it runs, End time off.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.focus
import qs.services.state
import "days.js" as Days

// For holidays: nothing is blocked through the day picked, inside the
// window too, and the block comes back on its own the day after (root
// reads config.json's `offUntil`; modules/focus). The day takes
// "DD/MM", "DD/MM/YYYY" or "YYYY-MM-DD"; Up, Down, the wheel and the
// page's Left and Right move it a day. Keyboard stops (`focusAt`): the
// day and Take time off, or End time off alone.
Group {
    id: group

    property int focusAt: -1
    // The day the field shows before Take time off: a week from today.
    property string draft: FocusConfig.shiftDate(FocusConfig.today(), 7)
    readonly property bool off: FocusConfig.offUntil !== ""
    readonly property int stops: off ? 1 : 2

    // "Fri, 8 Jan 2027" for "2027-01-08", in Qt's locale.
    function label(iso) {
        return Days.label(FocusConfig.parseDate(iso), iso);
    }

    function press(i) {
        if (off)
            FocusConfig.setOffUntil("");
        else if (i === 0)
            day.forceActiveFocus();
        else
            FocusConfig.setOffUntil(draft);
    }

    function step(i, dir) {
        if (off || i !== 0)
            return false;
        move(dir);
        return true;
    }

    // The draft moved `dir` days, never before today.
    function move(dir) {
        const next = FocusConfig.shiftDate(draft, dir);
        if (next !== "" && next >= FocusConfig.today())
            draft = next;
    }

    Caption {
        text: qsTrId("settings.timeOffGroup.timeOff")
    }

    Row {
        x: 12
        spacing: 12
        bottomPadding: 12

        Rectangle {
            visible: !group.off
            width: 120
            height: 32
            radius: 12
            color: Theme.fill
            border.width: day.activeFocus ? 2 : 0
            border.color: Theme.accent

            Accessible.role: Accessible.EditableText
            Accessible.name: qsTrId("settings.timeOffGroup.lastDayOff").arg(group.label(group.draft))

            TextInput {
                id: day

                anchors.fill: parent
                horizontalAlignment: TextInput.AlignHCenter
                verticalAlignment: TextInput.AlignVCenter
                text: group.label(group.draft)
                maximumLength: 24
                selectByMouse: true
                font.family: Theme.font
                font.pixelSize: Theme.fs(13)
                color: Theme.ink
                selectionColor: Theme.accentTint
                selectedTextColor: Theme.ink
                renderType: Theme.textRendering
                onActiveFocusChanged: if (activeFocus) {
                    text = group.draft;
                    selectAll();
                }
                onEditingFinished: {
                    const iso = FocusConfig.typedDate(text);
                    if (iso !== "" && iso >= FocusConfig.today())
                        group.draft = iso;
                    text = Qt.binding(() => group.label(group.draft));
                }
                Keys.onUpPressed: group.move(1)
                Keys.onDownPressed: group.move(-1)
                Keys.onEscapePressed: focus = false
            }

            Ring {
                shown: group.focusAt === 0 && !day.activeFocus
                cornerRadius: 12
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => group.move(event.angleDelta.y > 0 ? 1 : -1)
            }
        }

        PillButton {
            small: true
            text: group.off ? qsTrId("settings.timeOffGroup.endTimeOff") : qsTrId("settings.timeOffGroup.takeTimeOff")
            focused: group.focusAt === (group.off ? 0 : 1)
            onClicked: group.off ? FocusConfig.setOffUntil("") : FocusConfig.setOffUntil(group.draft)
        }
    }

    Hint {
        text: group.off ? qsTrId("settings.timeOffGroup.nothingIsBlockedThroughThe").arg(group.label(FocusConfig.offUntil)) : qsTrId("settings.timeOffGroup.liftsTheWholeBlockThrough")
    }
}
