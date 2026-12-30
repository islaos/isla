// What every contribution gets as `plugin`: the plugin's id, its settings, its texts and its helper.
import QtQuick
import qs.services.i18n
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

    readonly property Component helperComponent: Component {
        PluginHelper {}
    }

    // The text `key` in the interface's language, else in English; `count` picks a plural form and fills %n.
    function tr(key, count) {
        return Texts.text(texts, I18n.code, key, count);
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
