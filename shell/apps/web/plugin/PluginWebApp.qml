// A plugin's web view (PluginWebView) as an island web app: its page, zoom, script and messages.
import QtQuick
import QtWebEngine
import qs.apps.web
import qs.services.plugins.views
import qs.services.state
import "../../../services/state/base/steps.js" as Steps

// The page looks as its site draws it and sends no notifications: the
// plugin has its own ways to call the user.
WebApp {
    id: root

    // The PluginWebView.
    required property var modelData
    readonly property string viewName: modelData ? modelData.name : viewName
    readonly property string script: String(modelData?.script ?? "")

    appId: "plugin-" + viewName.replace("/", "-")
    appName: modelData?.label ?? ""
    home: modelData?.url ?? ""
    screen: PluginViews.name === viewName ? PluginViews.screen : ""
    restyled: false
    notifies: false
    scripts: ["/apps/web/plugin/js/core.js"].concat(script === "" ? [] : [script], ["/apps/web/js/zoom.js", "/apps/web/plugin/js/start.js"])
    zoom: IslaState.saved.pluginZooms[appId] ?? 1
    permissions: [WebEnginePermission.PermissionType.ClipboardReadWrite].concat(modelData?.microphone ? [WebEnginePermission.PermissionType.MediaAudioCapture] : [])

    function zoomBy(step) {
        IslaState.saved.pluginZooms = Object.assign({}, IslaState.saved.pluginZooms, {
            [appId]: Steps.zoomed(zoom, step, appId)
        });
    }

    function load(url) {
        failed = false;
        if (view !== null)
            view.url = url;
        else
            startUrl = String(url);
    }

    // Loaded from the first opening on.
    onScreenChanged: if (screen !== "")
        running = true
    // An address that came after the view opened.
    onHomeChanged: if (view !== null && !String(view.url).startsWith("http"))
        view.url = home
    onPageMessage: text => {
        if (!text.startsWith("isla:message:"))
            return;
        try {
            modelData?.message(JSON.parse(text.slice(13)));
        } catch (error) {
            console.warn("plugin view " + viewName + ": " + error); // i18n: not text
        }
    }
    onPageLoaded: modelData?.loaded()
    onCloseRequested: PluginViews.close()
    Component.onCompleted: modelData.page = root
}
