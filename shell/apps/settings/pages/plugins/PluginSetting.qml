pragma ComponentBehavior: Bound

// One declared setting as a Settings row: a switch, a choice, or a text or number field.
import QtQuick
import qs.apps.settings.parts
import qs.services.plugins
import qs.settings
import "../../../../services/plugins/rules.js" as Rules

SettingRow {
    id: row

    // { key, type, label, description, value, min, max, choices }
    property var setting
    property string plugin

    readonly property string type: setting?.type ?? ""

    function save(value) {
        PluginStore.change(Rules.setArgs(plugin, setting.key, value));
    }

    title: setting?.label ?? ""
    sub: setting?.description ?? ""
    stacked: type === "string" || type === "number" || type === "choice"

    Loader {
        width: row.stacked ? row.width - 16 : implicitWidth
        sourceComponent: row.type === "boolean" ? toggle : row.type === "choice" ? choice : row.type === "" ? null : field
    }

    Component {
        id: toggle

        Toggle {
            checked: row.setting?.value === true
            label: row.title
            onToggled: value => row.save(value)
        }
    }

    Component {
        id: choice

        Item {
            implicitHeight: segmented.implicitHeight

            Segmented {
                id: segmented

                label: row.title
                options: row.setting?.choices.map(c => [c.value, c.label]) ?? []
                current: row.setting?.value
                onPicked: value => row.save(value)
            }
        }
    }

    Component {
        id: field

        SettingsField {
            glyph: ""
            label: row.title
            text: String(row.setting?.value ?? "")
            placeholder: qsTrId("settings.pluginSetting.enterToSave")
            onSubmitted: value => row.save(value)
        }
    }
}
