// The Island page's "Language" group: follow the system, or pick one of the shipped catalogs.
import QtQuick
import qs.services.i18n
import qs.services.state
import qs.settings

SettingsCard {
    visible: I18n.options.length > 0
    label: qsTr("Language")

    SettingRow {
        stacked: true
        nixKey: "language" // i18n: not text
        title: qsTr("Language of the island")
        sub: qsTr("Text not translated yet stays in English")

        Segmented {
            label: qsTr("Language of the island")
            options: I18n.options
            current: IslaState.language
            onPicked: value => IslaState.setIslandPref("language", value)
        }
    }
}
