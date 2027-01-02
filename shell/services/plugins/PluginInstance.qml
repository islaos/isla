// One loaded plugin: its context, helper and the objects built from its QML files; all or nothing.
import QtQuick
import qs.plugin
import "rules.js" as Rules

QtObject {
    id: instance

    required property var entry
    readonly property string loadedKey: Rules.key(entry)
    property PluginContext context: null
    property var glances: []
    property var sources: []
    property var commands: []
    property var controls: []
    property var views: []
    // Why it did not load, "" while it did.
    property string error: ""
    // The settings' values as last sent, so a listing alone sends nothing.
    property string sent: ""

    readonly property Component contextComponent: Component {
        PluginContext {}
    }

    function settingsOf(list) {
        const values = {};
        for (const s of list)
            values[s.key] = s.value;
        return values;
    }

    // The object a plugin file declares; throws when it does not compile
    // or its root is not the facade type asked for.
    function make(file, type, properties) {
        const component = Qt.createComponent(Rules.fileUrl(file));
        if (component.status === Component.Error)
            throw new Error(component.errorString());
        const object = component.createObject(instance, Object.assign({
            plugin: context
        }, properties));
        if (!object || !(object instanceof type))
            throw new Error(file + ": the root item is the wrong type"); // i18n: not text
        return object;
    }

    function build() {
        context = contextComponent.createObject(instance, {
            pluginId: entry.id,
            texts: entry.texts ?? {},
            settings: settingsOf(entry.settings)
        });
        sent = JSON.stringify(settingsOf(entry.settings));
        if (entry.helper.length > 0)
            context.startHelper(entry.dir, entry.helper);
        glances = entry.glances.map(g => make(g.file, PluginGlance, {
                name: entry.id + "/" + g.id
            }));
        sources = entry.launcher.map(s => ({
                    plugin: entry.id,
                    id: s.id,
                    object: make(s.file, PluginSource, {})
                }));
        commands = entry.ipc.map(c => ({
                    plugin: entry.id,
                    id: c.id,
                    object: make(c.file, PluginCommand, {})
                }));
        controls = (entry.controls ?? []).map(c => make(c.file, PluginControl, {
                name: entry.id + "/" + c.id
            }));
        views = (entry.views ?? []).map(v => make(v.file, PluginScreen, {
                name: entry.id + "/" + v.id
            }));
    }

    function load() {
        try {
            build();
        } catch (failure) {
            error = Rules.reason(failure, entry.dir);
            console.warn("plugin " + entry.id + " failed: " + error); // i18n: not text
            context?.stopHelper();
            glances = [];
            sources = [];
            commands = [];
            controls = [];
            views = [];
        }
    }

    function update(next) {
        const values = settingsOf(next.settings);
        if (context && JSON.stringify(values) !== sent) {
            sent = JSON.stringify(values);
            context.settings = values;
        }
    }
}
