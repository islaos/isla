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

    label: qsTrId("settings.sizeGroup.sizeAndMotion")

    SettingRow {
        stacked: true
        nixKey: "uiScale" // i18n: not text
        title: qsTrId("settings.sizeGroup.interfaceSize")

        Segmented {
            label: qsTrId("settings.sizeGroup.interfaceSize")
            options: group.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.uiScale
            onPicked: value => group.set("uiScale", value)
        }
    }
    SettingRow {
        stacked: true
        nixKey: "textScale" // i18n: not text
        title: qsTrId("settings.sizeGroup.textSize")

        Segmented {
            label: qsTrId("settings.sizeGroup.textSize")
            options: group.percent([0.9, 1, 1.15, 1.3, 1.5])
            current: IslaState.textScale
            onPicked: value => group.set("textScale", value)
        }
    }
    SettingRow {
        nixKey: "noticeScale" // i18n: not text
        title: qsTrId("settings.sizeGroup.notifications")

        Segmented {
            label: qsTrId("settings.sizeGroup.notificationSize")
            options: [[1, qsTrId("settings.sizeGroup.normal")], [1.2, qsTrId("settings.sizeGroup.large")], [1.4, qsTrId("settings.sizeGroup.larger")]]
            current: IslaState.noticeScale
            onPicked: value => group.set("noticeScale", value)
        }
    }
    SettingRow {
        nixKey: "reducedMotion" // i18n: not text
        title: qsTrId("settings.sizeGroup.reducedMotion")
        sub: qsTrId("settings.sizeGroup.fadesInsteadOfSpringsEverywhere")

        Toggle {
            label: qsTrId("settings.sizeGroup.reducedMotion")
            checked: IslaState.reducedMotion
            onToggled: value => group.set("reducedMotion", value)
        }
    }
    SettingRow {
        title: qsTrId("settings.sizeGroup.demoMode")
        sub: qsTrId("settings.sizeGroup.hidesNamesAndMessagesFor")

        Toggle {
            label: qsTrId("settings.sizeGroup.demoMode")
            checked: Demo.active
            onToggled: value => Demo.set(value)
        }
    }
    SettingRow {
        indent: true
        off: !Demo.active
        nixKey: "demoHidesMusic" // i18n: not text
        title: qsTrId("settings.sizeGroup.hideMusicToo")

        Toggle {
            label: qsTrId("settings.sizeGroup.hideMusicToo")
            available: Demo.active
            checked: IslaState.demoHidesMusic
            onToggled: value => group.set("demoHidesMusic", value)
        }
    }
}
