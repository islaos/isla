// The base of a plugin's web view: one page, shared by every monitor, that stays loaded from its first opening on.
import QtQuick

PluginScreen {
    id: view

    // What it loads first; links to other hosts go to the browser.
    property url url
    // The view on a 1440p monitor; it scales with the monitor's height and
    // is never narrower than `minWidth`.
    property int baseWidth: 1100
    property int baseHeight: 720
    property int minWidth: 760
    // A script run in every load (`Qt.resolvedUrl("page.js")`):
    // `isla.send(value)` arrives as `message`.
    property url script
    // The page may record the microphone.
    property bool microphone: false
    // The page's WebApp; the host sets it.
    property var page: null

    signal message(var message)
    signal loaded

    function load(url) {
        page?.load(url);
    }

    function reload() {
        page?.reload();
    }

    // Runs JavaScript in the page, once it has loaded.
    function run(code) {
        page?.view?.runJavaScript(code);
    }
}
