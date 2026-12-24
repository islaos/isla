// The Island page's "The pill" group: hover, pin, the expanded modules, workspaces and the return to rest.
import QtQuick
import qs.services.state
import qs.settings

// Every control writes through IslaState.setIslandPref, so state.json and
// every island follow at once. Game mode hides the pin and keeps the saved
// one; the switch waits with it rather than write over it.
SettingsCard {
    id: group

    function set(key, value) {
        IslaState.setIslandPref(key, value);
    }

    label: qsTr("The pill")

    SettingRow {
        nixKey: "hover" // i18n: not text
        title: qsTr("On hover")
        sub: qsTr("What the minimal pill does under the pointer")

        Segmented {
            label: qsTr("On hover")
            options: [["none", qsTr("Nothing")], ["expand", qsTr("Expand")]]
            current: IslaState.hover
            onPicked: value => group.set("hover", value)
        }
    }
    SettingRow {
        nixKey: "pinned" // i18n: not text
        title: qsTr("Pin expanded pill")
        sub: qsTr("It stays open until you close it")

        Toggle {
            label: qsTr("Pin expanded pill")
            available: !IslaState.gameMode
            checked: IslaState.pinned
            onToggled: value => group.set("pinned", value)
        }
    }
    SettingRow {
        stacked: true
        nixKey: "expandWith" // i18n: not text
        title: qsTr("Expanded pill shows")
        sub: qsTr("In this order. Press a chip to add or remove it.")

        ModuleChips {
            width: parent.width
        }
    }
    SettingRow {
        nixKey: "workspaces" // i18n: not text
        title: qsTr("Show workspaces on the island")

        Toggle {
            label: qsTr("Show workspaces on the island")
            checked: IslaState.workspaces
            onToggled: value => group.set("workspaces", value)
        }
    }
    SettingRow {
        indent: true
        off: !IslaState.workspaces
        nixKey: "wsNumber" // i18n: not text
        title: qsTr("Only the number on the minimal pill")

        Toggle {
            label: qsTr("Only the number on the minimal pill")
            available: IslaState.workspaces
            checked: IslaState.wsNumber
            onToggled: value => group.set("wsNumber", value)
        }
    }
    SettingRow {
        stacked: true
        nixKey: "idleDelay" // i18n: not text
        title: qsTr("Return to rest after")

        Segmented {
            label: qsTr("Return to rest after")
            options: [[5000, "5 s"], [8000, "8 s"], [15000, "15 s"], [30000, "30 s"], [0, qsTr("Never")]]
            current: IslaState.idleDelay
            onPicked: value => group.set("idleDelay", value)
        }
    }
}
