pragma ComponentBehavior: Bound

// The scripts a web app injects into every load: its styles, the island palette, Demo mode's class and the behavior.
import QtQuick
import QtWebEngine
import qs.apps.web
import qs.services.core
import qs.services.demo

// Built from the app's partials (WebSources) and the page notifier's
// recorder. `app` is the WebApp the scripts belong to.
QtObject {
    id: root

    required property var app
    required property string recorder

    // The injected script with the saved state in front: the page's own
    // storage is not flushed reliably when the shell stops.
    function behaviorSource() {
        return app.behavior === "" ? "" : `${app.pageState}\n${app.behavior}`;
    }

    // The styles, the palette and Demo mode's class on <html>, which turns
    // the app's web/css/demo partials on.
    function styleSource() {
        return WebPage.styleScript("isla-css", app.stylesheet) + WebPage.styleScript("isla-colors", PagePalette.css) + WebPage.classScript("isla-demo", Demo.active);
    }

    // Injected into every load: the styles once as the document is created,
    // so the splash is black from the first frame, and again when it is
    // ready in case the page replaced <html>'s children meanwhile; the
    // behavior once it is ready (it waits for the app itself).
    function userScripts() {
        const styles = recorder + app.earlyScript + styleSource();
        const scripts = [];
        for (const point of [WebEngineScript.DocumentCreation, WebEngineScript.DocumentReady]) {
            const script = WebEngine.script();
            script.name = point === WebEngineScript.DocumentCreation ? "isla-early" : "isla-ready";
            script.sourceCode = point === WebEngineScript.DocumentReady ? styles + behaviorSource() : styles;
            script.injectionPoint = point;
            script.worldId = WebEngineScript.MainWorld;
            script.runsOnSubFrames = false;
            scripts.push(script);
        }
        return scripts;
    }

    function restyle() {
        if (app.view === null)
            return;
        app.view.userScripts.collection = userScripts();
        app.view.runJavaScript(styleSource());
    }

    // The script disposes of its previous run, so a changed file applies
    // live.
    function rerunBehavior() {
        if (app.view === null)
            return;
        app.view.userScripts.collection = userScripts();
        if (!app.view.loading && app.behavior !== "")
            app.view.runJavaScript(behaviorSource());
    }

    // The running page already knows its state; the next load must too.
    function refreshState() {
        if (app.view !== null)
            app.view.userScripts.collection = userScripts();
    }

    property Connections palette: Connections {
        target: PagePalette

        function onCssChanged() {
            root.restyle();
        }
    }

    property Connections demo: Connections {
        target: Demo

        function onActiveChanged() {
            root.restyle();
        }
    }

    // The app's sources and saved state changing re-inject them.
    property Connections source: Connections {
        target: root.app

        function onStylesheetChanged() {
            root.restyle();
        }

        function onBehaviorChanged() {
            root.rerunBehavior();
        }

        function onPageStateChanged() {
            root.refreshState();
        }
    }
}
