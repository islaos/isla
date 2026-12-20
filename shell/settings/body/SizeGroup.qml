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

    label: "Size and motion"

    SettingRow {
        stacked: true
        title: "Interface size"

        Segmented {
            label: "Interface size"
            options: group.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.uiScale
            onPicked: value => group.set("uiScale", value)
        }
    }
    SettingRow {
        stacked: true
        title: "Text size"

        Segmented {
            label: "Text size"
            options: group.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.textScale
            onPicked: value => group.set("textScale", value)
        }
    }
    SettingRow {
        title: "Notifications"

        Segmented {
            label: "Notification size"
            options: [[1, "Normal"], [1.2, "Large"], [1.4, "Larger"]]
            current: IslaState.noticeScale
            onPicked: value => group.set("noticeScale", value)
        }
    }
    SettingRow {
        title: "Reduced motion"
        sub: "Fades instead of springs, everywhere"

        Toggle {
            label: "Reduced motion"
            checked: IslaState.reducedMotion
            onToggled: value => group.set("reducedMotion", value)
        }
    }
    SettingRow {
        title: "Demo mode"
        sub: "Hides names and messages for screenshots"

        Toggle {
            label: "Demo mode"
            checked: Demo.active
            onToggled: value => Demo.set(value)
        }
    }
    SettingRow {
        indent: true
        off: !Demo.active
        title: "Hide music too"

        Toggle {
            label: "Hide music too"
            available: Demo.active
            checked: IslaState.demoHidesMusic
            onToggled: value => group.set("demoHidesMusic", value)
        }
    }
}
