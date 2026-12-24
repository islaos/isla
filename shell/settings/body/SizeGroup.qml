// The Island page's "Size and motion" group: interface, text and notification size, reduced motion and demo mode.
import QtQuick
import qs.services.demo
import qs.services.state
import qs.settings

// Each choice applies at once to every island (IslaState.setIslandPref);
// Theme turns the sizes into its `ui`, `text` and `notice` factors.
SettingsCard {
    id: group

    function percent(values) {
        return values.map(v => [v, Math.round(v * 100) + "%"]);
    }

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

    label: qsTr("Size and motion")

    SettingRow {
        stacked: true
        nixKey: "uiScale" // i18n: not text
        title: qsTr("Interface size")

        Segmented {
            label: qsTr("Interface size")
            options: group.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.uiScale
            onPicked: value => group.set("uiScale", value)
        }
    }
    SettingRow {
        stacked: true
        nixKey: "textScale" // i18n: not text
        title: qsTr("Text size")

        Segmented {
            label: qsTr("Text size")
            options: group.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.textScale
            onPicked: value => group.set("textScale", value)
        }
    }
    SettingRow {
        nixKey: "noticeScale" // i18n: not text
        title: qsTr("Notifications")

        Segmented {
            label: qsTr("Notification size")
            options: [[1, qsTr("Normal")], [1.2, qsTr("Large")], [1.4, qsTr("Larger")]]
            current: IslaState.noticeScale
            onPicked: value => group.set("noticeScale", value)
        }
    }
    SettingRow {
        nixKey: "reducedMotion" // i18n: not text
        title: qsTr("Reduced motion")
        sub: qsTr("Fades instead of springs, everywhere")

        Toggle {
            label: qsTr("Reduced motion")
            checked: IslaState.reducedMotion
            onToggled: value => group.set("reducedMotion", value)
        }
    }
    SettingRow {
        title: qsTr("Demo mode")
        sub: qsTr("Hides names and messages for screenshots")

        Toggle {
            label: qsTr("Demo mode")
            checked: Demo.active
            onToggled: value => Demo.set(value)
        }
    }
    SettingRow {
        indent: true
        off: !Demo.active
        nixKey: "demoHidesMusic" // i18n: not text
        title: qsTr("Hide music too")

        Toggle {
            label: qsTr("Hide music too")
            available: Demo.active
            checked: IslaState.demoHidesMusic
            onToggled: value => group.set("demoHidesMusic", value)
        }
    }
}
