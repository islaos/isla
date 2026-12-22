pragma ComponentBehavior: Bound

// One plugin's group: its switch and state, what it asks for, and its settings while it is on.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.plugins
import qs.services.state
import qs.settings

Group {
    id: item

    // One object of `isla-plugin list --json`, undefined as it leaves.
    property var entry
    property bool focused: false

    readonly property string failure: entry ? PluginHost.failure(entry) : ""
    readonly property string warning: entry?.warning ?? ""

    function press() {
        toggle.flip();
    }

    function about() {
        const by = entry.author ? " by " + entry.author : "";
        const from = entry.source === "nix" ? ", from Nix" : "";
        return [entry.version + by + from, entry.description].filter(t => t).join(". ");
    }

    delay: 120

    SwitchRow {
        id: toggle

        glyph: Theme.glyph.puzzle
        title: item.entry?.name ?? ""
        sub: !item.entry ? "" : item.failure !== "" ? "Failed: " + item.failure : item.about()
        subColor: item.failure !== "" ? Theme.danger : Theme.inkDim
        checked: item.entry?.enabled ?? false
        // A broken one can still be turned off.
        available: !!item.entry && (item.entry.enabled || !item.entry.error)
        focused: item.focused
        onToggled: value => PluginStore.change([value ? "enable" : "disable", item.entry.id])
    }

    Hint {
        text: item.warning
        color: Theme.danger
    }

    Hint {
        text: !item.entry ? "" : "Permissions: " + (item.entry.permissions.join(", ") || "none declared")
    }

    Repeater {
        model: item.entry?.enabled ? item.entry.settings.length : 0

        delegate: PluginSetting {
            required property int index

            setting: item.entry?.settings[index]
            plugin: item.entry?.id ?? ""
        }
    }
}
