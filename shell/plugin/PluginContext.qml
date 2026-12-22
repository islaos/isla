// What every contribution gets as `plugin`: the plugin's id, its settings and its helper.
import QtQuick

QtObject {
    id: context

    property string pluginId
    // { key: value } as plugin.json declares them; reassigned on a change.
    property var settings: ({})
    // The helper process, null without one in plugin.json.
    property PluginHelper helper: null
    readonly property string helperFailure: helper?.failure ?? ""

    readonly property Component helperComponent: Component {
        PluginHelper {}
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
