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

    label: "The pill"

    SettingRow {
        title: "On hover"
        sub: "What the minimal pill does under the pointer"

        Segmented {
            label: "On hover"
            options: [["none", "Nothing"], ["expand", "Expand"]]
            current: IslaState.hover
            onPicked: value => group.set("hover", value)
        }
    }
    SettingRow {
        title: "Pin expanded pill"
        sub: "It stays open until you close it"

        Toggle {
            label: "Pin expanded pill"
            available: !IslaState.gameMode
            checked: IslaState.pinned
            onToggled: value => group.set("pinned", value)
        }
    }
    SettingRow {
        stacked: true
        title: "Expanded pill shows"
        sub: "In this order. Press a chip to add or remove it."

        ModuleChips {
            width: parent.width
        }
    }
    SettingRow {
        title: "Show workspaces on the island"

        Toggle {
            label: "Show workspaces on the island"
            checked: IslaState.workspaces
            onToggled: value => group.set("workspaces", value)
        }
    }
    SettingRow {
        indent: true
        off: !IslaState.workspaces
        title: "Only the number on the minimal pill"

        Toggle {
            label: "Only the number on the minimal pill"
            available: IslaState.workspaces
            checked: IslaState.wsNumber
            onToggled: value => group.set("wsNumber", value)
        }
    }
    SettingRow {
        stacked: true
        title: "Return to rest after"

        Segmented {
            label: "Return to rest after"
            options: [[5000, "5 s"], [8000, "8 s"], [15000, "15 s"], [30000, "30 s"], [0, "Never"]]
            current: IslaState.idleDelay
            onPicked: value => group.set("idleDelay", value)
        }
    }
}
