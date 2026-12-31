// The Island page's "Language" group: follow the system, or pick one of the shipped catalogs.
import QtQuick
import qs.services.i18n
import qs.services.state
import qs.settings

SettingsCard {
    visible: I18n.options.length > 0
    label: qsTrId("settings.languageGroup.language")

    SettingRow {
        stacked: true
        nixKey: "language" // i18n: not text
        title: qsTrId("settings.languageGroup.languageOfTheIsland")
        sub: qsTrId("settings.languageGroup.textNotTranslatedYetStays")

        Segmented {
            label: qsTrId("settings.languageGroup.languageOfTheIsland")
            options: I18n.options
            current: IslaState.language
            onPicked: value => IslaState.setIslandPref("language", value)
        }
    }
}
