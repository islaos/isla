pragma ComponentBehavior: Bound

// The Focus page's schedule: the days the block runs (Monday first, named by Qt's locale) and its From and To times.
import QtQuick
import qs.control.display
import qs.control.parts
import qs.apps.settings.parts
import qs.services.focus
import qs.services.state
import qs.settings
import qs.services.i18n

// Inside the window a day that is on stays on, From only moves earlier and
// To only later (FocusConfig refuses the rest; the chip or step simply
// does nothing). Keyboard stops (`focusAt`): From and To, Left and Right
// moving 15 minutes, Enter typing.
Group {
    id: group

    property int focusAt: -1

    function edit(i) {
        (i === 0 ? from : to).edit();
    }

    function step(i, dir) {
        (i === 0 ? from : to).step(dir);
    }

    // "Mon" for ISO day 1, from Qt's locale (Qt counts Monday as 1 too).
    function dayName(d) {
        return I18n.locale.dayName(d % 7, Locale.ShortFormat);
    }

    Caption {
        text: qsTrId("settings.scheduleGroup.schedule")
    }

    Flow {
        x: 12
        width: parent.width - 24
        spacing: 6
        bottomPadding: 12

        Repeater {
            model: [1, 2, 3, 4, 5, 6, 7]

            delegate: Chip {
                required property int modelData
                readonly property bool day: FocusConfig.schedule.days.includes(modelData)

                interactive: true
                on: day
                dim: day && !FocusConfig.canNarrow
                text: group.dayName(modelData)
                onClicked: FocusConfig.setDay(modelData, !day)
            }
        }
    }

    Row {
        x: 12
        spacing: 16
        bottomPadding: 12

        TimeField {
            id: from

            label: qsTrId("settings.scheduleGroup.from")
            value: FocusConfig.schedule.start
            focused: group.focusAt === 0
            onPicked: hm => FocusConfig.setTime("start", hm)
        }
        TimeField {
            id: to

            label: qsTrId("settings.scheduleGroup.to")
            value: FocusConfig.schedule.end
            focused: group.focusAt === 1
            onPicked: hm => FocusConfig.setTime("end", hm)
        }
    }

    Hint {
        text: FocusConfig.schedule.days.length === 0 ? qsTrId("settings.scheduleGroup.noDayIsOnSo") : qsTrId("settings.scheduleGroup.sitesAndAppsAreBlocked")
    }
}
