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

    label: qsTrId("settings.pillGroup.thePill")

    SettingRow {
        nixKey: "hover" // i18n: not text
        title: qsTrId("settings.pillGroup.onHover")
        sub: qsTrId("settings.pillGroup.whatTheMinimalPillDoes")

        Segmented {
            label: qsTrId("settings.pillGroup.onHover")
            options: [["none", qsTrId("settings.pillGroup.nothing")], ["expand", qsTrId("settings.pillGroup.expand")]]
            current: IslaState.hover
            onPicked: value => group.set("hover", value)
        }
    }
    SettingRow {
        nixKey: "pinned" // i18n: not text
        title: qsTrId("settings.pillGroup.pinExpandedPill")
        sub: qsTrId("settings.pillGroup.itStaysOpenUntilYou")

        Toggle {
            label: qsTrId("settings.pillGroup.pinExpandedPill")
            available: !IslaState.gameMode
            checked: IslaState.pinned
            onToggled: value => group.set("pinned", value)
        }
    }
    SettingRow {
        stacked: true
        nixKey: "expandWith" // i18n: not text
        title: qsTrId("settings.pillGroup.expandedPillShows")
        sub: qsTrId("settings.pillGroup.inThisOrderPressA")

        ModuleChips {
            width: parent.width
        }
    }
    SettingRow {
        nixKey: "workspaces" // i18n: not text
        title: qsTrId("settings.pillGroup.showWorkspacesOnTheIsland")

        Toggle {
            label: qsTrId("settings.pillGroup.showWorkspacesOnTheIsland")
            checked: IslaState.workspaces
            onToggled: value => group.set("workspaces", value)
        }
    }
    SettingRow {
        indent: true
        off: !IslaState.workspaces
        nixKey: "wsNumber" // i18n: not text
        title: qsTrId("settings.pillGroup.onlyTheNumberOnThe")

        Toggle {
            label: qsTrId("settings.pillGroup.onlyTheNumberOnThe")
            available: IslaState.workspaces
            checked: IslaState.wsNumber
            onToggled: value => group.set("wsNumber", value)
        }
    }
    SettingRow {
        stacked: true
        nixKey: "idleDelay" // i18n: not text
        title: qsTrId("settings.pillGroup.returnToRestAfter")

        Segmented {
            label: qsTrId("settings.pillGroup.returnToRestAfter")
            options: [[5000, "5 s"], [8000, "8 s"], [15000, "15 s"], [30000, "30 s"], [0, qsTrId("settings.pillGroup.never")]]
            current: IslaState.idleDelay
            onPicked: value => group.set("idleDelay", value)
        }
    }
}
