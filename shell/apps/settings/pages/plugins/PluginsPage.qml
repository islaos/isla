pragma ComponentBehavior: Bound

// The Settings app's Plugins: each installed plugin with its switch, state, permissions and the settings it declares.
import QtQuick
import qs.apps.settings.parts
import qs.control
import qs.control.parts
import qs.services.plugins

// Keyboard stops: each plugin's switch; its settings are Tab stops.
ControlPage {
    id: page

    readonly property var entries: PluginStore.entries

    sections: [view.keys.group("plugins", entries.length, 1, i => (items.itemAt(i) as PluginItem)?.press())]

    Component.onCompleted: PluginStore.watching = Qt.binding(() => page.shown)
    Component.onDestruction: PluginStore.watching = false

    Group {
        shown: page.shown
        delay: 80

        Hint {
            topPadding: 8
            bottomPadding: 8
            text: [PluginStore.missing ? qsTrId("settings.pluginsPage.islaPluginWasNotFound") : page.entries.length === 0 ? qsTrId("settings.pluginsPage.noPluginsInstalledAddOne") : "", qsTrId("settings.pluginsPage.aPluginRunsInsideThe")].filter(t => t).join(" ")
        }
    }

    Repeater {
        id: items

        // A count, so a change to one plugin keeps the others' fields.
        model: page.entries.length

        delegate: PluginItem {
            required property int index

            entry: page.entries[index]
            shown: page.shown
            focused: page.view.keys.indexIn("plugins") === index
        }
    }
}
