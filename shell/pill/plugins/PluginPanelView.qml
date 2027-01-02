// A plugin's own view (PluginView) on one monitor: the island grows into its content.
import QtQuick
import qs.pill
import qs.services.plugins.views
import qs.services.state
import qs.ui

// Opened by hand it holds the keyboard like any app view. Raised by the
// plugin it takes none, so nobody's typing lands in it; a press on it makes
// it a normal one (PluginViews.engage).
Activity {
    id: panel

    required property string screenName

    // The view to show here, or null.
    readonly property var target: PluginViews.screen === screenName && PluginViews.view?.content !== undefined ? PluginViews.view : null
    // The same, kept while the island closes over it.
    property var view: null
    readonly property Item content: loader.item as Item

    name: "plugin" // i18n: not text
    priority: 95
    wanted: target !== null
    keyboard: !PluginViews.raised
    radius: view?.radius ?? 28
    implicitWidth: Math.max(160, Math.min(720, content?.implicitWidth ?? 0))
    implicitHeight: Math.max(48, Math.min(480, content?.implicitHeight ?? 0))

    function takeKeys() {
        if (shown && keyboard && content)
            content.forceActiveFocus();
    }

    onTargetChanged: {
        if (target === null)
            return;
        unload.stop();
        view = target;
    }
    onShownChanged: {
        takeKeys();
        if (!shown)
            unload.restart();
    }
    onKeyboardChanged: takeKeys()
    onDismissRequested: PluginViews.close()
    Keys.onEscapePressed: PluginViews.close()

    Timer {
        id: unload

        interval: 800
        onTriggered: if (panel.target === null)
            panel.view = null
    }

    HoverHandler {
        enabled: panel.shown
        onHoveredChanged: PluginViews.held = hovered
    }

    // Passive: the press also reaches the button or field under it.
    PointHandler {
        enabled: panel.shown && PluginViews.raised
        onActiveChanged: if (active)
            PluginViews.engage()
    }

    Reveal {
        anchors.fill: parent
        shown: panel.shown
        delay: 90
        fromScale: 0.96

        Loader {
            id: loader

            anchors.fill: parent
            sourceComponent: panel.view?.content ?? null
            onLoaded: panel.takeKeys()
        }
    }
}
