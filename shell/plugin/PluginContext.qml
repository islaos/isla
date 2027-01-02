// What every contribution gets as `plugin`: the plugin's id, its settings, its texts and its helper.
import QtQuick
import qs.services.i18n
import qs.services.plugins.views
import "../services/plugins/texts.js" as Texts

QtObject {
    id: context

    property string pluginId
    // { key: value } as plugin.json declares them; reassigned on a change.
    property var settings: ({})
    // { language: { key: text } }, from the plugin's i18n folder.
    property var texts: ({})
    // The helper process, null without one in plugin.json.
    property PluginHelper helper: null
    readonly property string helperFailure: helper?.failure ?? ""

    // The id of its view on screen, "" without one.
    readonly property string openView: PluginViews.name.startsWith(pluginId + "/") ? PluginViews.name.slice(pluginId.length + 1) : ""

    readonly property Component helperComponent: Component {
        PluginHelper {}
    }

    // The text `key` in the interface's language, else in English; `count` picks a plural form and fills %n.
    function tr(key, count) {
        return Texts.text(texts, I18n.code, key, count);
    }

    // Opens its view `id` on the focused monitor; false when it has none.
    function open(id) {
        return PluginViews.open(pluginId + "/" + id);
    }

    // Brings the view up by itself, without the keyboard, for 20 s; false
    // (and nothing happens) while the island is busy or in do not disturb.
    function raise(id) {
        return PluginViews.raise(pluginId + "/" + id);
    }

    function close() {
        if (openView !== "")
            PluginViews.close();
    }

    // A raised view counts as closed: the user asks for it now.
    function toggle(id) {
        if (openView === id && !PluginViews.raised)
            close();
        else
            open(id);
    }

    function startHelper(dir, argv) {
        helper = helperComponent.createObject(context, {
            dir: dir,
            argv: argv,
            name: "plugin " + pluginId // i18n: not text
        });
        helper.settings = Qt.binding(() => context.settings);
        helper.start();
    }

    function stopHelper() {
        helper?.stop();
    }

    function log(text) {
        console.log("plugin " + pluginId + ": " + text); // i18n: not text
    }
}
