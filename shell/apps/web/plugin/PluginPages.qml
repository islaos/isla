pragma Singleton

// One web app per web view the loaded plugins have.
import QtQuick
import Quickshell
import qs.services.plugins.registry

Singleton {
    id: root

    property var apps: []

    readonly property Component appComponent: Component {
        PluginWebApp {}
    }

    function sync() {
        const views = PluginRegistry.views.filter(v => v.url !== undefined);
        const gone = apps.filter(a => !views.includes(a.modelData));
        const fresh = views.filter(v => !apps.some(a => a.modelData === v));
        if (gone.length + fresh.length === 0)
            return;
        apps = apps.filter(a => !gone.includes(a)).concat(fresh.map(v => appComponent.createObject(root, {
                modelData: v
            })));
        // After the islands let go of their frames.
        for (const app of gone)
            app.destroy(500);
    }

    Component.onCompleted: sync()

    Connections {
        target: PluginRegistry

        function onViewsChanged() {
            root.sync();
        }
    }
}
