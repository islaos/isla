// The settings card's Size group: the interface size, the text size on top of it, and how large notifications open.
import QtQuick
import qs.services.state
import qs.settings

// Each choice applies at once to every island (IslaState.setIslandPref);
// Theme turns them into its `ui`, `text` and `notice` factors.
SettingsCard {
    id: section

    function percent(values) {
        return values.map(v => [v, Math.round(v * 100) + "%"]);
    }

    SettingRow {
        stacked: true
        title: "Interface size"
        sub: "The whole island. Super+Alt+= and Super+Alt+- change it, Super+Alt+0 resets to 100%"

        Segmented {
            label: "Interface size"
            options: section.percent(IslaState.uiScales)
            current: IslaState.uiScale
            onPicked: value => IslaState.setIslandPref("uiScale", value)
        }
    }
    SettingRow {
        stacked: true
        title: "Text size"
        sub: "On top of the interface size"

        Segmented {
            label: "Text size"
            options: section.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.textScale
            onPicked: value => IslaState.setIslandPref("textScale", value)
        }
    }
    SettingRow {
        title: "Notifications"
        sub: "How much larger than the rest they open"

        Segmented {
            label: "Notifications"
            options: [[1, "Normal"], [1.2, "Large"], [1.4, "Larger"]]
            current: IslaState.noticeScale
            onPicked: value => IslaState.setIslandPref("noticeScale", value)
        }
    }
}
