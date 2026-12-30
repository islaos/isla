// Annotate's layer over one monitor: a full screen surface under the island that takes the pointer and the keyboard, loads the Isla.Ink layer (ink/InkLayer) by URL so a missing module costs Annotate alone, and holds Capture's pick lists.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
// Never used by name here: the import is what makes Quickshell list the
// folder's types, which InkLayer (loaded by URL) needs for its siblings.
// It compiles nothing, so a missing Isla.Ink still costs Annotate alone.
import qs.annotate.ink
import qs.capture
import qs.services.annotate
import qs.services.capture

// In the top layer as `isla-annotate`, ordered below the island by
// modules/hyprland.lua (the toolbar stays on top and clickable: the
// island's input mask is the pill). A finished shot or Done hides it at
// once while its PNG is written. A focus grab over it and the island
// hands it the keyboard (Exclusive focus would send every click on the
// monitor here, the toolbar's too); a click on another monitor ends the
// grab without ending the session, and the next press on the layer or
// the next toolbar button used takes it back (the toolbar's through a
// brief Exclusive focus, since a click on the island hands this surface
// no keyboard by itself; after the button's release, so the focus never
// moves between a press and its release). During Capture's countdown it
// takes no pointer at all (an empty input mask: clicks reach the windows
// under it) and holds the keyboard, so Esc still cancels.
PanelWindow {
    id: overlay

    required property Item island
    readonly property PanelWindow islandWindow: island.QsWindow.window as PanelWindow
    readonly property bool counting: Capture.phase === "countdown" && Annotate.stage === "capture"
    property bool grabbed: true
    property bool pulling: false

    screen: islandWindow?.screen ?? null
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: Annotate.phase !== "closing"
    mask: counting ? through : null

    WlrLayershell.namespace: "isla-annotate"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: pulling || counting ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand

    Region {
        id: through
    }

    HyprlandFocusGrab {
        windows: overlay.islandWindow ? [overlay, overlay.islandWindow] : [overlay]
        active: overlay.grabbed && overlay.visible && !overlay.counting
        onCleared: overlay.grabbed = false
    }

    // A toolbar button used takes the keyboard back as a press on the
    // layer does: Exclusive for a moment moves the focus here, then
    // OnDemand keeps it without taking the monitor's clicks.
    Connections {
        target: Annotate

        function onToolbarUsed() {
            if (overlay.grabbed)
                return;
            overlay.grabbed = true;
            overlay.pulling = true;
            pull.restart();
        }
    }

    Timer {
        id: pull

        interval: 100
        onTriggered: overlay.pulling = false
    }

    // The layer starts its capture on completion: it gets the island, the
    // screen and this window (its presses take the grab back) as initial
    // properties.
    Loader {
        id: layer

        anchors.fill: parent
        focus: true
        Component.onCompleted: setSource(Qt.resolvedUrl("ink/InkLayer.qml"), {
            island: overlay.island,
            screen: overlay.screen,
            overlay: overlay
        })
        onStatusChanged: {
            if (status !== Loader.Error)
                return;
            console.warn("isla: Annotate is unavailable (Isla.Ink did not load)"); // i18n: not text
            Qt.callLater(Annotate.unavailable);
        }
    }

    // Capture's pick lists (audio, options, folder), under the bar.
    CaptureMenu {
        anchors.fill: parent
        onDone: layer.forceActiveFocus()
    }
}
