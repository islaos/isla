pragma Singleton

// What the loaded plugins contribute, as plain lists: the leaf the glance registry, the island's state and the launcher read.
import QtQuick
import Quickshell
import "../rules.js" as Rules

// PluginHost writes it; it imports nothing of the shell, so anything may
// import it. Empty (and free) while no plugin is enabled.
Singleton {
    id: root

    // GlanceDef objects, named "<plugin>/<id>".
    property var glances: []
    // [{ plugin, id, object }] of PluginSource and PluginCommand objects.
    property var sources: []
    property var commands: []
    // PluginControl objects, named "<plugin>/<id>".
    property var controls: []
    // PluginView and PluginWebView objects, named "<plugin>/<id>".
    property var views: []
    readonly property var names: glances.map(g => g.name)

    signal faulted(string plugin, string reason)
    // How a source's last search went, "" when it answered.
    signal searched(string plugin, string reason)

    function guard(plugin, run, fallback) {
        try {
            return run();
        } catch (error) {
            faulted(plugin, String(error));
            return fallback;
        }
    }

    // A control's options, well formed.
    function options(control) {
        return Rules.options(control.options);
    }

    function pick(control, value) {
        if (control.available && value !== "" && value !== control.current)
            guard(control.plugin.pluginId, () => control.pick(value), null);
    }

    function result(source, found, done) {
        return {
            name: found.title,
            score: found.score,
            system: {
                title: found.title,
                sub: found.sub,
                glyph: found.glyph,
                words: "",
                act: () => {
                    done();
                    root.guard(source.plugin, () => source.object.activate(found.item), null);
                }
            }
        };
    }

    // The launcher's rows for `query`; `done` closes the launcher.
    function search(query, done) {
        if (query.trim() === "")
            return [];
        return sources.reduce((all, source) => {
            let found = [], failure = "";
            try {
                found = Rules.results(source.object.search(query));
            } catch (error) {
                failure = String(error);
            }
            searched(source.plugin, failure);
            return all.concat(found.map(f => result(source, f, done)));
        }, []);
    }

    function command(name, argument) {
        const found = commands.find(c => c.plugin + ":" + c.id === name);
        if (!found)
            return "no command " + name; // i18n: not text
        return String(guard(found.plugin, () => found.object.run(argument), "failed")); // i18n: not text
    }
}
