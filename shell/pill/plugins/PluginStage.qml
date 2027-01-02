pragma ComponentBehavior: Bound

// The island body with the plugins' views (PluginViews) among its activities: their own QML, and web pages.
import QtQuick
import Quickshell
import qs.apps.web.plugin
import qs.pill

ActivityStage {
    id: stage

    required property string screenName
    required property var output
    required property var picker

    readonly property var pluginPages: activities.filter(a => a instanceof PluginPageView)

    PluginPanelView {
        screenName: stage.screenName
    }

    Repeater {
        model: ScriptModel {
            values: PluginPages.apps
        }

        PluginPageView {
            required property PluginWebApp modelData

            app: modelData
            output: stage.output
            picker: stage.picker
        }
    }
}
