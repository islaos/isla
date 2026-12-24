pragma ComponentBehavior: Bound

// The Features map's overlay on one monitor: a layer surface over the scrim with the card, mapped only while it shows or fades, holding the keyboard while it is up.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services.guide
import qs.services.island
import qs.services.modal
import qs.services.state
import qs.ui.motion
import "map.js" as Map

// The window switcher's overlay (SwitcherWindow) for the map: a surface
// sized to the card and its shadow, centred by Hyprland in the overlay
// layer above the island and the scrim. Closed, it is unmapped and holds
// no card (a Loader), so the map costs nothing until Super+/. While up a
// focus grab hands it the keyboard; a click anywhere else ends the grab,
// which closes it.
PanelWindow {
    id: win

    required property ShellScreen modelData
    // Empty once the monitor is gone and this window is being torn down.
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool here: screenName !== "" && Guide.screen === screenName
    readonly property bool up: Guide.shown && here
    // Room for the card's shadow (blur 80, 24 down) on every side.
    readonly property int margin: 112
    // The height the card may take: 48 clear above and below.
    readonly property real room: (modelData ? modelData.height / Theme.ui : 1080) - 96

    screen: modelData
    implicitWidth: Math.max(1, Math.min(modelData ? modelData.width : 0, Math.ceil(Theme.ui * (Map.cardWidth() + 2 * margin))))
    implicitHeight: Math.max(1, Math.min(modelData ? modelData.height : 0, Math.ceil(Theme.ui * (Math.min(room, Map.fullHeight(IslaState.featureView)) + 2 * margin))))
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: motion.visible
    onVisibleChanged: {
        Modal.mapOverlay(win, visible);
        if (here)
            Guide.mapped = visible;
    }
    Component.onDestruction: {
        Modal.mapOverlay(win, false);
        if (here)
            Guide.mapped = false;
    }
    mask: Region {
        item: win.up ? card.item as Item : null
    }

    WlrLayershell.namespace: "isla-guide"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: up ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    // Its QQuickWindow: the motion's frames, and the dev frame timing
    // (isladevframes).
    readonly property QtObject frames: stage.Window.window
    onFramesChanged: if (screenName !== "")
        Guide.register(screenName, frames)

    HyprlandFocusGrab {
        windows: [win]
        active: win.up
        onCleared: Guide.close()
    }

    OverlayMotion {
        id: motion

        shown: win.up
        window: win.frames
    }

    ScrimHold {
        active: win.up
        screen: win.screenName
        // A click on the scrim ends the focus grab, which closes it.
        catches: false
    }

    // Everything at the interface size, scaled as one.
    Item {
        id: stage

        width: win.width / Theme.ui
        height: win.height / Theme.ui
        scale: Theme.ui
        transformOrigin: Item.TopLeft

        Loader {
            id: card

            anchors.centerIn: parent
            active: motion.visible

            sourceComponent: GuideCard {
                room: win.room
                up: win.up
                scale: motion.scale
                opacity: motion.opacity
            }
        }

        GuideKeys {
            up: win.up
        }
    }
}
