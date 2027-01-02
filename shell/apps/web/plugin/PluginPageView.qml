// A plugin's web view on one monitor: the island grows into its page.
import qs.apps.web

WebAppView {
    name: app.appId
    baseWidth: (app as PluginWebApp)?.modelData?.baseWidth ?? 1100
    baseHeight: (app as PluginWebApp)?.modelData?.baseHeight ?? 720
    minWidth: (app as PluginWebApp)?.modelData?.minWidth ?? 760
}
