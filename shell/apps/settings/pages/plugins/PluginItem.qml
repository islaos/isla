pragma ComponentBehavior: Bound

// One plugin's group: its switch and state, what it asks for, and its settings while it is on.
import QtQuick
import qs.apps.settings.parts
import qs.control.parts
import qs.services.i18n
import qs.services.plugins
import qs.services.state
import qs.settings
import "../../../../services/i18n/fill.js" as Sentence
import "../../../../services/plugins/texts.js" as Texts

Group {
    id: item

    // One object of `isla-plugin list --json`, undefined as it leaves.
    property var entry
    property bool focused: false

    readonly property string failure: entry ? PluginHost.failure(entry) : ""
    readonly property string warning: entry?.warning ?? ""

    // The manifest's own text, translated when the plugin has it.
    function own(name, fallback) {
        return Texts.manifest(entry?.texts, I18n.code, name, fallback ?? "");
    }

    function press() {
        toggle.flip();
    }

    function about() {
        const by = entry.author ? Sentence.fill(qsTrId("settings.pluginItem.by"), [entry.version, entry.author]) : entry.version;
        const from = entry.source === "nix" ? qsTrId("settings.pluginItem.fromNix").arg(by) : by;
        // i18n: not text
        return [from, own("description", entry.description)].filter(t => t).join(". ");
    }

    // Isla's own reasons in the chosen language; the rest comes as it is.
    function reason(text) {
        if (text === "the helper keeps exiting") // i18n: not text
            return qsTrId("settings.pluginItem.theHelperKeepsExiting"); // i18n: not text
        if (text === "the helper did not say ready within 3 s") // i18n: not text
            return qsTrId("settings.pluginItem.theHelperDidNotSay"); // i18n: not text
        return text;
    }

    delay: 120

    SwitchRow {
        id: toggle

        glyph: Theme.glyph.puzzle
        // i18n: not text
        title: item.own("name", item.entry?.name)
        sub: !item.entry ? "" : item.failure !== "" ? qsTrId("settings.pluginItem.failed").arg(item.reason(item.failure)) : item.about()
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
        // i18n: not text
        text: !item.entry ? "" : qsTrId("settings.pluginItem.permissions").arg(item.entry.permissions.map((p, i) => item.own("permissions." + i, p)).join(", ") || qsTrId("settings.pluginItem.noneDeclared"))
    }

    Repeater {
        model: item.entry?.enabled ? item.entry.settings.length : 0

        delegate: PluginSetting {
            required property int index

            setting: Texts.setting(item.entry?.texts, I18n.code, item.entry?.settings[index])
            plugin: item.entry?.id ?? ""
        }
    }
}
